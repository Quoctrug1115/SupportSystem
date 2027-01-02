import time
from datetime import UTC, datetime, timedelta

import jwt
import pytest
from fastapi.testclient import TestClient
from sqlalchemy import text

from messagesafe.api import security
from messagesafe.api.main import app
from messagesafe.api.settings import get_settings

from .conftest import tables_containing

PUBLIC = {"/api/v1/auth/login", "/api/v1/auth/token", "/api/v1/auth/refresh", "/api/v1/health"}
LOGIN = {"username": "viewer", "client": "mobile"}


def every_endpoint():
    for path, methods in app.openapi()["paths"].items():
        for method in methods:
            yield method.upper(), path


def test_every_endpoint_needs_a_sign_in(server):
    protected = [(m, p) for m, p in every_endpoint() if p not in PUBLIC]
    assert len(protected) >= 25
    for method, path in protected:
        url = path.replace("{run_id}", "1").replace("{case_id}", "1").replace("{position}", "1").replace("{session_id}", "x")
        assert server.request(method, url, json={}).status_code == 401, (method, path)


SETTINGS = {"based_on": "other", "rules": {}, "note": "test"}


@pytest.mark.parametrize("method, path, body, lowest", [
    ("POST", "/analyze", {"text": "hello"}, "viewer"),
    ("GET", "/samples", None, "viewer"),
    ("GET", "/cases", None, "viewer"),
    ("GET", "/runs", None, "viewer"),
    ("GET", "/runs/1/export.csv", None, "viewer"),
    ("GET", "/models/current", None, "viewer"),
    ("GET", "/rules", None, "viewer"),
    ("POST", "/runs", {}, "analyst"),
    ("POST", "/runs/sweep", {"a": {}, "seeds": 5}, "analyst"),
    ("POST", "/runs/thresholds", {}, "analyst"),
    ("PUT", "/rules", SETTINGS, "admin"),
    ("GET", "/audit", None, "admin"),
])
def test_roles(api, method, path, body, lowest):
    for role in security.ROLES:
        status = api(role).request(method, path, json=body).status_code
        if security.ROLES.index(role) >= security.ROLES.index(lowest):
            assert status not in (401, 403), role
        else:
            assert status == 403, role


def test_wrong_password_and_unknown_user_look_the_same(server):
    wrong = server.post("/api/v1/auth/login", json=LOGIN | {"password": "wrong"})
    unknown = server.post("/api/v1/auth/login", json=LOGIN | {"username": "nobody", "password": "wrong"})
    assert wrong.status_code == unknown.status_code == 401
    assert wrong.json() == unknown.json()


def test_a_password_typed_as_username_is_not_logged(server, db):
    server.post("/api/v1/auth/login", json=LOGIN | {"username": "my-secret-password", "password": "x"})
    assert db.execute(text("SELECT username, action FROM audit_log")).all() == [(None, "login_failed")]
    assert tables_containing(db, "my-secret-password") == []


def test_five_wrong_passwords_lock_the_account_for_a_minute(server, monkeypatch):
    attempt = lambda password: server.post("/api/v1/auth/login", json=LOGIN | {"password": password})
    assert [attempt("wrong").status_code for _ in range(5)] == [401] * 5
    locked = attempt(get_settings().demo_password)
    assert locked.status_code == 429 and int(locked.headers["Retry-After"]) > 50
    now = time.monotonic()
    monkeypatch.setattr(security.time, "monotonic", lambda: now + 61)
    assert attempt(get_settings().demo_password).status_code == 200


def test_bad_tokens_are_refused(server, viewer):
    claims = jwt.decode(viewer.tokens["access_token"], options={"verify_signature": False})
    sign = lambda changed, key=get_settings().jwt_secret, algorithm="HS256": jwt.encode(claims | changed, key, algorithm)
    status = lambda token: server.get("/api/v1/auth/me", headers={"Authorization": f"Bearer {token}"}).status_code
    assert status(sign({})) == 200
    assert status(sign({"exp": datetime.now(UTC) - timedelta(seconds=1)})) == 401
    assert status(sign({}, key="another secret that is long enough to sign with")) == 401
    assert status(sign({}, key="", algorithm="none")) == 401
    assert status(viewer.tokens["refresh_token"]) == 401  # a refresh token is not an access token


def test_access_token_is_short_lived(viewer):
    claims = jwt.decode(viewer.tokens["access_token"], options={"verify_signature": False})
    assert 14 * 60 < claims["exp"] - time.time() <= 15 * 60


def refresh(api, token):
    return api.post("/auth/refresh", json={"refresh_token": token})


def test_signing_out_works_at_once(viewer):
    assert viewer.get("/auth/me").status_code == 200
    assert viewer.post("/auth/logout").status_code == 204
    assert viewer.get("/auth/me").status_code == 401
    assert refresh(viewer, viewer.tokens["refresh_token"]).status_code == 401


def test_using_an_old_refresh_token_ends_the_session(viewer, db):
    first = viewer.tokens["refresh_token"]
    second = refresh(viewer, first).json()["refresh_token"]
    assert second != first
    db.execute(text("UPDATE sessions SET refreshed_at = now() - interval '11 seconds'"))
    db.commit()
    assert refresh(viewer, first).status_code == 401
    assert refresh(viewer, second).status_code == 401  # the newest one is gone too: the thief may hold it
    assert viewer.get("/auth/me").status_code == 401


def test_a_quick_retry_with_the_same_refresh_token_is_fine(viewer):
    first = viewer.tokens["refresh_token"]
    one, two = refresh(viewer, first).json(), refresh(viewer, first).json()
    assert one["refresh_token"] == two["refresh_token"]
    assert refresh(viewer, two["refresh_token"]).status_code == 200


def test_web_keeps_the_refresh_token_in_a_protected_cookie(server):
    with TestClient(app, base_url="https://testserver") as browser:
        answer = browser.post("/api/v1/auth/login", json={"username": "viewer", "password": get_settings().demo_password, "client": "web"})
        assert answer.json()["refresh_token"] is None
        cookie = answer.headers["set-cookie"].lower()
        assert all(part in cookie for part in ("httponly", "secure", "samesite=strict", "path=/api/v1/auth"))
        assert browser.post("/api/v1/auth/refresh").status_code == 200  # the browser sends the cookie by itself


def test_mobile_gets_no_cookie(viewer):
    assert viewer.tokens["refresh_token"]
    assert not viewer.client.cookies


def test_role_change_applies_to_the_next_request(admin, db):
    assert admin.get("/audit").status_code == 200
    db.execute(text("UPDATE users SET role = 'viewer' WHERE username = 'admin'"))
    db.commit()
    assert admin.get("/audit").status_code == 403


def test_signing_out_another_device(api, analyst):
    phone, laptop = api("viewer"), api("viewer")
    listed = laptop.ok("GET", "/auth/sessions")
    assert [x["current"] for x in listed].count(True) == 1
    other = next(x["id"] for x in listed if not x["current"])
    assert analyst.delete(f"/auth/sessions/{other}").status_code == 404  # not their device
    assert laptop.delete(f"/auth/sessions/{other}").status_code == 204
    assert phone.get("/auth/me").status_code == 401
    assert laptop.get("/auth/me").status_code == 200
