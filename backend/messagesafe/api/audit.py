"""The audit log: who did what and when.

Message text and notes must never get in here. Only pass ids, settings and counts as `detail`.
Analyzing a message without saving it is not logged at all.
"""

from sqlalchemy.orm import Session

from .tables import AuditEntry, User


def record(db: Session, user: User | None, action: str, target: str | None = None, **detail: str | int | float | bool | None) -> None:
    """Add an entry. It is saved together with the change it describes, or not at all."""
    db.add(AuditEntry(user_id=user and user.id, username=user and user.username, action=action, target=target, detail=detail))
