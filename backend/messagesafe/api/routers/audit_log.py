"""The audit log, for admins."""

from typing import Annotated

from fastapi import APIRouter, Query
from sqlalchemy import func, select

from .. import schemas as s
from ..db import Db
from ..security import Admin
from ..tables import AuditEntry

router = APIRouter(prefix="/audit", tags=["audit"])


@router.get("")
def entries(caller: Admin, db: Db, action: Annotated[str | None, Query(max_length=40)] = None, username: Annotated[str | None, Query(max_length=40)] = None,
            page: Annotated[int, Query(ge=1)] = 1, page_size: Annotated[int, Query(ge=1, le=100)] = 20) -> s.Page[s.AuditOut]:
    """Who did what and when, newest first. Never contains message text or notes."""
    conditions = [column == value for column, value in ((AuditEntry.action, action), (AuditEntry.username, username)) if value]
    total = db.scalar(select(func.count(AuditEntry.id)).where(*conditions))
    found = db.scalars(select(AuditEntry).where(*conditions).order_by(AuditEntry.id.desc()).offset((page - 1) * page_size).limit(page_size))
    return s.Page(items=list(found), total=total, page=page, page_size=page_size)
