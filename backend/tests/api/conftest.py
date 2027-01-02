"""API tests use their own database, which is created again for every test run. Your data is not touched."""

import os

os.environ["POSTGRES_DB"] = os.environ.get("MESSAGESAFE_TEST_DB", "messagesafe_test")

import pytest
from fastapi.testclient import TestClient
from pydantic import ValidationError
from sqlalchemy import text
from sqlalchemy.exc import OperationalError
from sqlalchemy.orm import Session

from messagesafe.api import security
from messagesafe.api.db import get_engine
from messagesafe.api.fresh_db import create_fresh_db
from messagesafe.api.main import app
from messagesafe.api.settings import get_settings
from messagesafe.api.tables import Base
from messagesafe.rules import RULES_VERSION


@pytest.fixture(scope="session")
def database():
    try:
        create_fresh_db()
    except (OperationalError, ValidationError):
        pytest.skip("The API tests need the database. Start it with: make db")


@pytest.fixture
def db(database):
    with Session(get_engine()) as session:
        yield session


@pytest.fixture(autouse=True)
def clean_up(database):
    """Every test starts with the demo run and the original rules only."""
    yield
    security.limiter.__init__()
    with Session(get_engine()) as db:
        for statement in ("DELETE FROM cases", "DELETE FROM runs WHERE owner_id IS NOT NULL", "DELETE FROM sessions", "DELETE FROM audit_log",
                          f"DELETE FROM ruleset_revisions WHERE version <> '{RULES_VERSION}'", "UPDATE users SET role = username, active = true"):
            db.execute(text(statement))
        db.commit()


@pytest.fixture(scope="session")
def server(database):
    with TestClient(app, base_url="https://testserver") as client:
        yield client


def tables_containing(db, word):
    """Names of all tables where any column of any row contains the word."""
    return [t.name for t in Base.metadata.sorted_tables
            if db.scalar(text(f'SELECT count(*) FROM "{t.name}" AS row WHERE row::text ILIKE :word'), {"word": f"%{word}%"})]


class Api:
    """A signed-in user: api("viewer").get("/cases")."""

    def __init__(self, username: str):
        self.client = TestClient(app, base_url="https://testserver/api/v1")
        answer = self.client.post("/auth/login", json={"username": username, "password": get_settings().demo_password, "client": "mobile"})
        assert answer.status_code == 200, answer.text
        self.tokens = answer.json()
        self.client.headers["Authorization"] = f"Bearer {self.tokens['access_token']}"

    def __getattr__(self, method):
        return getattr(self.client, method)

    def ok(self, method: str, path: str, **kwargs):
        answer = self.client.request(method, path, **kwargs)
        assert answer.is_success, answer.text
        return answer.json() if answer.content else None


@pytest.fixture
def api(server):
    return Api


@pytest.fixture
def viewer(api):
    return api("viewer")


@pytest.fixture
def analyst(api):
    return api("analyst")


@pytest.fixture
def admin(api):
    return api("admin")
