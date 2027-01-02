"""Sign in, refresh, sign out, list devices."""

from datetime import UTC, datetime
from typing import Annotated

from fastapi import APIRouter, Cookie, Depends, Response
from fastapi.security import OAuth2PasswordRequestForm
from sqlalchemy import delete, select

from .. import audit
from .. import schemas as s
from .. import security
from ..db import Db
from ..errors import ApiError, not_found
from ..settings import get_settings
from ..tables import LoginSession, User

router = APIRouter(prefix="/auth", tags=["auth"])
COOKIE = "messagesafe_refresh"
COOKIE_PATH = "/api/v1/auth"


def _sign_in(db: Db, username: str, password: str, client: str) -> LoginSession:
    try:
        user = security.check_login(db, username, password)
    except ApiError as error:
        if error.code == "wrong_login":
            # People sometimes type the password into the username field, so an unknown name is not logged.
            audit.record(db, db.scalar(select(User).where(User.username == username)), "login_failed", client=client)
            db.commit()
        raise
    db.execute(delete(LoginSession).where(LoginSession.user_id == user.id, LoginSession.expires_at < datetime.now(UTC)))
    session = security.start_session(db, user, client)
    audit.record(db, user, "signed_in", client=client)
    db.commit()
    return session


def _tokens(session: LoginSession, response: Response) -> s.TokenOut:
    refresh = security.refresh_token(session)
    if session.client == "web":  # JavaScript cannot read this cookie, so an injected script cannot steal it
        response.set_cookie(COOKIE, refresh, expires=session.expires_at, path=COOKIE_PATH, httponly=True, secure=True, samesite="strict")
    return s.TokenOut(access_token=security.access_token(session), expires_in=get_settings().access_minutes * 60,
                      refresh_token=refresh if session.client == "mobile" else None, user=session.user)


@router.post("/login", responses={401: {"model": s.Problem}, 429: {"model": s.Problem}})
def login(body: s.LoginIn, response: Response, db: Db) -> s.TokenOut:
    """Sign in. Web gets the refresh token as an HttpOnly cookie, mobile gets it in the answer."""
    return _tokens(_sign_in(db, body.username, body.password, body.client), response)


@router.post("/token", include_in_schema=False)
def token_for_docs(form: Annotated[OAuth2PasswordRequestForm, Depends()], db: Db) -> dict:
    """Used by the Authorize button on the /docs page."""
    return {"access_token": security.access_token(_sign_in(db, form.username, form.password, "docs")), "token_type": "bearer"}


@router.post("/refresh", responses={401: {"model": s.Problem}})
def refresh(response: Response, db: Db, body: s.RefreshIn | None = None,
            cookie: Annotated[str | None, Cookie(alias=COOKIE, include_in_schema=False)] = None) -> s.TokenOut:
    """Get a new access token. The refresh token is replaced too, and the old one stops working."""
    try:
        session = security.rotate(db, body.refresh_token if body else cookie or "")
    except security.RefreshReused as reused:
        reused.session.revoked_at = datetime.now(UTC)
        audit.record(db, reused.session.user, "session_revoked", reason="an old refresh token was used again")
        db.commit()
        raise ApiError(401, "signed_out", "Your session has ended. Please sign in again.") from None
    db.commit()
    return _tokens(session, response)


@router.post("/logout", status_code=204)
def logout(caller: security.Viewer, response: Response, db: Db) -> None:
    """Sign out this device. Its tokens stop working at once."""
    caller.session.revoked_at = datetime.now(UTC)
    audit.record(db, caller.user, "signed_out", client=caller.session.client)
    db.commit()
    response.delete_cookie(COOKIE, path=COOKIE_PATH, httponly=True, secure=True, samesite="strict")


@router.get("/me")
def me(caller: security.Viewer) -> s.UserOut:
    return caller.user


def _open_sessions(user: User):
    return select(LoginSession).where(LoginSession.user_id == user.id, LoginSession.revoked_at.is_(None), LoginSession.expires_at > datetime.now(UTC))


@router.get("/sessions")
def sessions(caller: security.Viewer, db: Db) -> list[s.SessionOut]:
    """Devices where you are signed in."""
    found = db.scalars(_open_sessions(caller.user).order_by(LoginSession.created_at.desc()))
    return [s.SessionOut(**{f: getattr(x, f) for f in ("id", "client", "created_at", "refreshed_at", "expires_at")}, current=x.id == caller.session.id) for x in found]


@router.delete("/sessions/{session_id}", status_code=204)
def sign_out_device(session_id: str, caller: security.Viewer, db: Db) -> None:
    session = db.scalar(_open_sessions(caller.user).where(LoginSession.id == session_id))
    if session is None:
        raise not_found("Session")
    session.revoked_at = datetime.now(UTC)
    audit.record(db, caller.user, "session_revoked", client=session.client, reason="signed out by the user")
    db.commit()
