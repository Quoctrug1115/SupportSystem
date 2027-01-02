"""Passwords, tokens and permission checks.

Signing in creates a session row and returns two tokens:
  - an access token, valid for 15 minutes, sent with every request
  - a refresh token, used only to get a new access token

Each refresh token works once. If an old one shows up again, someone may have copied it, so the whole
session is revoked. Every request also checks the session row, so signing out works immediately
instead of after 15 minutes.
"""

import time
import uuid
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta
from functools import lru_cache
from typing import Annotated

import jwt
from argon2 import PasswordHasher
from argon2.exceptions import InvalidHashError, VerifyMismatchError
from fastapi import Depends
from fastapi.security import OAuth2PasswordBearer
from sqlalchemy import select
from sqlalchemy.orm import Session

from .db import Db
from .errors import ApiError
from .settings import get_settings
from .tables import LoginSession, User

ROLES = ("viewer", "analyst", "admin")  # each role includes the ones before it
REUSE_GRACE_SECONDS = 10  # two browser tabs, or a retry after a lost answer, may send the same refresh token
MAX_FAILED_LOGINS = 5
LOCK_SECONDS = 60

_hasher = PasswordHasher()


# --- Passwords ---


def hash_password(password: str) -> str:
    return _hasher.hash(password)


def password_matches(password_hash: str, password: str) -> bool:
    try:
        return _hasher.verify(password_hash, password)
    except (VerifyMismatchError, InvalidHashError):  # the database file contains no password, see dump.py
        return False


@lru_cache
def _unknown_user_hash() -> str:
    return hash_password("nobody has this password")


class LoginLimiter:
    """Blocks a username for a minute after 5 wrong passwords in a row."""

    def __init__(self) -> None:
        self._failed: dict[str, tuple[int, float]] = {}

    def check(self, username: str) -> None:
        count, last = self._failed.get(username, (0, 0.0))
        wait = LOCK_SECONDS - (time.monotonic() - last)
        if count >= MAX_FAILED_LOGINS and wait > 0:
            raise ApiError(429, "too_many_attempts", f"Too many wrong passwords. Try again in {wait:.0f} seconds.", {"Retry-After": f"{wait:.0f}"})
        if wait <= 0:
            self._failed.pop(username, None)

    def failed(self, username: str) -> None:
        if len(self._failed) > 10_000:
            self._failed.clear()
        self._failed[username] = (self._failed.get(username, (0, 0.0))[0] + 1, time.monotonic())

    def succeeded(self, username: str) -> None:
        self._failed.pop(username, None)


limiter = LoginLimiter()


def check_login(db: Session, username: str, password: str) -> User:
    limiter.check(username)
    user = db.scalar(select(User).where(User.username == username, User.active))
    # Also hash when the user does not exist, so the response time does not reveal which usernames exist.
    if not password_matches(user.password_hash if user else _unknown_user_hash(), password) or user is None:
        limiter.failed(username)
        raise ApiError(401, "wrong_login", "Wrong username or password.")
    limiter.succeeded(username)
    return user


# --- Tokens ---


def start_session(db: Session, user: User, client: str) -> LoginSession:
    session = LoginSession(id=uuid.uuid4().hex, user_id=user.id, client=client, refresh_number=1,
                           expires_at=datetime.now(UTC) + timedelta(days=get_settings().session_days))
    db.add(session)
    db.flush()
    return session


def access_token(session: LoginSession) -> str:
    expires = min(datetime.now(UTC) + timedelta(minutes=get_settings().access_minutes), session.expires_at)
    return _sign({"aud": "access", "sid": session.id, "exp": expires})


def refresh_token(session: LoginSession) -> str:
    return _sign({"aud": "refresh", "sid": session.id, "n": session.refresh_number, "exp": session.expires_at})


def _sign(claims: dict) -> str:
    return jwt.encode(claims, get_settings().jwt_secret, algorithm="HS256")


def _read(token: str, purpose: str) -> dict:
    return jwt.decode(token, get_settings().jwt_secret, algorithms=["HS256"], audience=purpose, options={"require": ["exp", "sid"]})


class RefreshReused(Exception):
    def __init__(self, session: LoginSession):
        self.session = session


def rotate(db: Session, token: str) -> LoginSession:
    """Check a refresh token and replace it. The caller then issues new tokens for the session."""
    signed_out = ApiError(401, "signed_out", "Your session has ended. Please sign in again.")
    try:
        claims = _read(token, "refresh")
    except jwt.InvalidTokenError:
        raise signed_out from None
    session = db.scalar(select(LoginSession).where(LoginSession.id == claims["sid"]).with_for_update())
    if session is None or not is_open(session):
        raise signed_out
    if claims["n"] == session.refresh_number:
        session.refresh_number += 1
        session.refreshed_at = datetime.now(UTC)
        return session
    just_replaced = claims["n"] == session.refresh_number - 1 and datetime.now(UTC) - session.refreshed_at < timedelta(seconds=REUSE_GRACE_SECONDS)
    if just_replaced:
        return session  # the caller gets the newest tokens again
    raise RefreshReused(session)


def is_open(session: LoginSession) -> bool:
    return session.revoked_at is None and session.expires_at > datetime.now(UTC) and session.user.active


# --- Who is calling ---


@dataclass(frozen=True)
class Caller:
    user: User
    session: LoginSession


_bearer = OAuth2PasswordBearer(tokenUrl="/api/v1/auth/token", auto_error=False)


def current_caller(db: Db, token: Annotated[str | None, Depends(_bearer)]) -> Caller:
    unauthorized = ApiError(401, "not_signed_in", "Please sign in.", {"WWW-Authenticate": "Bearer"})
    if not token:
        raise unauthorized
    try:
        claims = _read(token, "access")
    except jwt.InvalidTokenError:
        raise unauthorized from None
    session = db.get(LoginSession, claims["sid"])
    if session is None or not is_open(session):
        raise unauthorized
    return Caller(session.user, session)


def _at_least(role: str):
    allowed = ROLES[ROLES.index(role) :]

    def check(caller: Annotated[Caller, Depends(current_caller)]) -> Caller:
        if caller.user.role not in allowed:
            raise ApiError(403, "not_allowed", f"This needs the {role} role. You are signed in as {caller.user.role}.")
        return caller

    return check


Viewer = Annotated[Caller, Depends(_at_least("viewer"))]
Analyst = Annotated[Caller, Depends(_at_least("analyst"))]
Admin = Annotated[Caller, Depends(_at_least("admin"))]
