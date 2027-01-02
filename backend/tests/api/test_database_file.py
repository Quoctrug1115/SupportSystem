"""database/messagesafe.sql, the database file for the hand-in."""

import pytest
from sqlalchemy import create_engine, text
from sqlalchemy.orm import Session

from messagesafe.api.seed import seed
from messagesafe.api.security import password_matches
from messagesafe.api.settings import get_settings
from messagesafe.api.tables import Base, Run, User
from messagesafe.paths import ROOT

SQL = (ROOT / "database" / "messagesafe.sql").read_text(encoding="utf-8")
# Everything that comes with the project, without times and ids
CONTENT = {"alembic_version": "*", "dataset_versions": "version, manifest", "model_versions": "version, default_model, low, high, report", "messages": "*",
           "samples": "*", "ruleset_revisions": "version, settings", "runs": "seed, size, fingerprint, summary", "run_items": "*", "users": "username, name, role"}


@pytest.fixture
def loaded(database):
    """An empty database, and then the file."""
    url = get_settings().database_url
    server = create_engine(url.set(database="messagesafe"), isolation_level="AUTOCOMMIT")
    with server.connect() as connection:
        connection.execute(text("DROP DATABASE IF EXISTS messagesafe_loaded WITH (FORCE)"))
        connection.execute(text("CREATE DATABASE messagesafe_loaded"))
    engine = create_engine(url.set(database="messagesafe_loaded"))
    with engine.begin() as connection:
        connection.connection.cursor().execute(SQL)
        connection.execute(text("SET search_path TO public"))
    yield engine
    engine.dispose()
    with server.connect() as connection:
        connection.execute(text("DROP DATABASE messagesafe_loaded WITH (FORCE)"))


def test_the_file_contains_no_password_and_nothing_from_a_user():
    assert "$argon2" not in SQL
    for table in ("sessions", "audit_log", "cases"):
        assert f"CREATE TABLE public.{table} " in SQL
        assert f"INSERT INTO public.{table} " not in SQL


def test_the_file_has_the_same_content_as_a_new_database(loaded, db):
    with Session(loaded) as file:
        for table, columns in CONTENT.items():
            content = text(f"SELECT count(*), md5(string_agg(row::text, '' ORDER BY row::text)) FROM (SELECT {columns} FROM {table}) AS row")
            assert file.execute(content).one() == db.execute(content).one(), f"{table} has changed. Write the file again with: make dump"
        assert {t.name for t in Base.metadata.sorted_tables} | {"alembic_version"} == set(file.scalars(text("SELECT tablename FROM pg_tables WHERE schemaname = 'public'")))


def test_the_system_can_start_on_the_file(loaded):
    with Session(loaded) as file:
        assert not password_matches(file.query(User).first().password_hash, "not set")
        seed(file)
        for user in file.query(User):
            assert password_matches(user.password_hash, get_settings().demo_password)
        assert file.query(Run).count() == 1
