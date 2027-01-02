"""A database only for tests, next to the real one."""

from alembic import command
from sqlalchemy import create_engine, text
from sqlalchemy.orm import Session

from messagesafe.api.db import get_engine
from messagesafe.api.seed import alembic_config, seed
from messagesafe.api.settings import get_settings


def create_fresh_db() -> None:
    """Delete the test database, create it again and load what comes with the project."""
    name = get_settings().postgres_db
    assert name.startswith("messagesafe_"), "this would delete the real database"
    server = create_engine(get_settings().database_url.set(database="messagesafe"), isolation_level="AUTOCOMMIT")
    with server.connect() as connection:
        connection.execute(text(f"DROP DATABASE IF EXISTS {name} WITH (FORCE)"))
        connection.execute(text(f"CREATE DATABASE {name}"))
    command.upgrade(alembic_config(), "head")
    with Session(get_engine()) as db:
        seed(db)
