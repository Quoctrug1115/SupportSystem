"""A new database next to the real one, for the tests and for the database file."""

from alembic import command
from sqlalchemy import create_engine, text
from sqlalchemy.orm import Session

from .db import get_engine
from .seed import alembic_config, seed
from .settings import get_settings


def create_fresh_db() -> None:
    """Delete the database named in POSTGRES_DB, create it again and load what comes with the project."""
    drop_db()
    with _server() as connection:
        connection.execute(text(f"CREATE DATABASE {get_settings().postgres_db}"))
    command.upgrade(alembic_config(), "head")
    with Session(get_engine()) as db:
        seed(db)


def drop_db() -> None:
    name = get_settings().postgres_db
    assert name.startswith("messagesafe_"), "this would delete the real database"
    with _server() as connection:
        connection.execute(text(f"DROP DATABASE IF EXISTS {name} WITH (FORCE)"))


def _server():
    return create_engine(get_settings().database_url.set(database="messagesafe"), isolation_level="AUTOCOMMIT").connect()
