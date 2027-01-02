"""Alembic uses the tables and the connection of the API."""

from alembic import context

from messagesafe.api.db import get_engine
from messagesafe.api.tables import Base

with get_engine().connect() as connection:
    context.configure(connection=connection, target_metadata=Base.metadata)
    with context.begin_transaction():
        context.run_migrations()
