"""Database connection."""

from collections.abc import Iterator
from functools import lru_cache
from typing import Annotated

from fastapi import Depends
from sqlalchemy import Engine, create_engine
from sqlalchemy.orm import Session

from .settings import get_settings


@lru_cache
def get_engine() -> Engine:
    # hide_parameters: a database error must not write message text to the log.
    return create_engine(get_settings().database_url, hide_parameters=True, pool_pre_ping=True)


def get_db() -> Iterator[Session]:
    with Session(get_engine()) as db:
        yield db


Db = Annotated[Session, Depends(get_db)]
