"""Database tables."""

from datetime import datetime

from sqlalchemy import CheckConstraint, DateTime, ForeignKey, Index, MetaData, String, Text, func
from sqlalchemy.dialects.postgresql import ARRAY, JSONB
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column, relationship


class Base(DeclarativeBase):
    metadata = MetaData(naming_convention={
        "ix": "ix_%(table_name)s_%(column_0_N_name)s",
        "uq": "uq_%(table_name)s_%(column_0_N_name)s",
        "ck": "ck_%(table_name)s_%(constraint_name)s",
        "fk": "fk_%(table_name)s_%(column_0_name)s",
        "pk": "pk_%(table_name)s",
    })
    type_annotation_map = {datetime: DateTime(timezone=True), dict: JSONB, list: JSONB, str: Text, list[str]: ARRAY(Text)}


def one_of(column: str, *values: str) -> CheckConstraint:
    return CheckConstraint(f"{column} IN ({', '.join(repr(v) for v in values)})", name=column)


# --- People and access ---


class User(Base):
    __tablename__ = "users"
    __table_args__ = (one_of("role", "viewer", "analyst", "admin"),)

    id: Mapped[int] = mapped_column(primary_key=True)
    username: Mapped[str] = mapped_column(String(40), unique=True)
    name: Mapped[str] = mapped_column(String(80))
    role: Mapped[str] = mapped_column(String(10))
    password_hash: Mapped[str]
    active: Mapped[bool] = mapped_column(server_default="true")
    created_at: Mapped[datetime] = mapped_column(server_default=func.now())


class LoginSession(Base):
    """One signed-in browser or phone. Revoking it signs that device out at once."""

    __tablename__ = "sessions"
    __table_args__ = (one_of("client", "web", "mobile", "docs"),)

    id: Mapped[str] = mapped_column(String(32), primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    client: Mapped[str] = mapped_column(String(10))
    refresh_number: Mapped[int] = mapped_column(server_default="1")  # only the refresh token with this number is valid
    refreshed_at: Mapped[datetime] = mapped_column(server_default=func.now())
    created_at: Mapped[datetime] = mapped_column(server_default=func.now())
    expires_at: Mapped[datetime]
    revoked_at: Mapped[datetime | None]

    user: Mapped[User] = relationship()


class AuditEntry(Base):
    """Who did what and when. Never contains message text or notes."""

    __tablename__ = "audit_log"

    id: Mapped[int] = mapped_column(primary_key=True)
    at: Mapped[datetime] = mapped_column(server_default=func.now(), index=True)
    user_id: Mapped[int | None] = mapped_column(ForeignKey("users.id", ondelete="SET NULL"))
    username: Mapped[str | None] = mapped_column(String(40))
    action: Mapped[str] = mapped_column(String(40), index=True)
    target: Mapped[str | None] = mapped_column(String(40))
    detail: Mapped[dict] = mapped_column(server_default="{}")


# --- Versioned data, models and rules ---


class DatasetVersion(Base):
    __tablename__ = "dataset_versions"

    version: Mapped[str] = mapped_column(String(40), primary_key=True)
    manifest: Mapped[dict]  # source, checksum, license, counts, quality checks


class ModelVersion(Base):
    __tablename__ = "model_versions"

    version: Mapped[str] = mapped_column(String(20), primary_key=True)
    dataset_version: Mapped[str] = mapped_column(ForeignKey("dataset_versions.version"))
    default_model: Mapped[str] = mapped_column(String(10))
    low: Mapped[float]
    high: Mapped[float]
    report: Mapped[dict]  # everything that training measured


class RulesetRevision(Base):
    """Rules are never changed in place. Each change adds a revision, and the newest one is active."""

    __tablename__ = "ruleset_revisions"

    id: Mapped[int] = mapped_column(primary_key=True)
    version: Mapped[str] = mapped_column(String(20), unique=True)
    settings: Mapped[dict]  # only the differences from the rule file: {"link": {"weight": 1}}
    note: Mapped[str | None] = mapped_column(String(200))
    created_by: Mapped[int | None] = mapped_column(ForeignKey("users.id", ondelete="SET NULL"))
    created_at: Mapped[datetime] = mapped_column(server_default=func.now())

    author: Mapped[User | None] = relationship()


class Message(Base):
    """Masked validation messages, the source of every simulation."""

    __tablename__ = "messages"
    __table_args__ = (one_of("label", "ham", "spam"),)

    id: Mapped[str] = mapped_column(String(20), primary_key=True)
    dataset_version: Mapped[str] = mapped_column(ForeignKey("dataset_versions.version"))
    label: Mapped[str] = mapped_column(String(4))
    text: Mapped[str]


class SampleMessage(Base):
    """The prepared messages shown under "Saved samples"."""

    __tablename__ = "samples"
    __table_args__ = (one_of("source", "uci_test", "made_up"), one_of("label", "ham", "spam"))

    id: Mapped[str] = mapped_column(String(10), primary_key=True)
    title: Mapped[str] = mapped_column(String(120))
    text: Mapped[str]
    source: Mapped[str] = mapped_column(String(10))
    scenario: Mapped[str | None] = mapped_column(String(4))
    msg_id: Mapped[str | None] = mapped_column(String(20))
    label: Mapped[str | None] = mapped_column(String(4))
    translation: Mapped[str | None]


# --- What users create ---

LANGUAGES = ("en", "vi", "unknown")
LEVELS = ("low", "uncertain", "high", "insufficient")
RECOMMENDATIONS = ("no_action", "review", "verify_source", "caution", "caution_verify")


class Run(Base):
    """One simulation. The settings fully determine the result, which `fingerprint` proves."""

    __tablename__ = "runs"
    __table_args__ = (one_of("model", "nb", "logreg", "svm"), CheckConstraint("low <= high", name="thresholds"))

    id: Mapped[int] = mapped_column(primary_key=True)
    owner_id: Mapped[int | None] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)  # None: demo data
    parent_id: Mapped[int | None] = mapped_column(ForeignKey("runs.id", ondelete="SET NULL"))  # the run this is a what-if of
    created_at: Mapped[datetime] = mapped_column(server_default=func.now())
    seed: Mapped[int]
    size: Mapped[int]
    spam_rate: Mapped[float]
    model: Mapped[str] = mapped_column(String(10))
    low: Mapped[float]
    high: Mapped[float]
    cost_missed_spam: Mapped[float]
    cost_false_alarm: Mapped[float]
    cost_manual_review: Mapped[float]
    model_version: Mapped[str] = mapped_column(ForeignKey("model_versions.version"))
    ruleset_version: Mapped[str] = mapped_column(ForeignKey("ruleset_revisions.version"))
    summary: Mapped[dict]
    fingerprint: Mapped[str] = mapped_column(String(16), index=True)
    duration_ms: Mapped[float]
    note: Mapped[str | None] = mapped_column(String(500))

    owner: Mapped[User | None] = relationship()

    @property
    def code(self) -> str:
        return f"RUN-{self.id:03d}"


class RunItem(Base):
    __tablename__ = "run_items"
    __table_args__ = (one_of("level", *LEVELS), one_of("recommendation", *RECOMMENDATIONS), one_of("language", *LANGUAGES))

    run_id: Mapped[int] = mapped_column(ForeignKey("runs.id", ondelete="CASCADE"), primary_key=True)
    position: Mapped[int] = mapped_column(primary_key=True)
    at_seconds: Mapped[int]
    msg_id: Mapped[str] = mapped_column(ForeignKey("messages.id"))
    language: Mapped[str] = mapped_column(String(8))
    level: Mapped[str] = mapped_column(String(12))
    score: Mapped[int | None]
    warned: Mapped[bool]
    points: Mapped[int]
    signs: Mapped[list[str]]
    recommendation: Mapped[str] = mapped_column(String(20))

    message: Mapped[Message] = relationship()


class Case(Base):
    """A message that a user chose to save. Only the masked text is stored, and only its owner can see it."""

    __tablename__ = "cases"
    __table_args__ = (
        one_of("level", *LEVELS), one_of("recommendation", *RECOMMENDATIONS), one_of("language", *LANGUAGES),
        one_of("decision", "pending", "safe", "spam", "checking"), Index(None, "owner_id", "id"),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    owner_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"))
    created_at: Mapped[datetime] = mapped_column(server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(server_default=func.now())
    sample_id: Mapped[str | None] = mapped_column(ForeignKey("samples.id", ondelete="SET NULL"))
    run_id: Mapped[int | None] = mapped_column(ForeignKey("runs.id", ondelete="SET NULL"))
    msg_id: Mapped[str | None] = mapped_column(String(20))

    text: Mapped[str | None]  # masked; None after "Clear message"
    phrases: Mapped[list]  # what influenced the score; emptied by "Clear message"
    signs: Mapped[list]  # matched rules: id, weight, position in the text

    language: Mapped[str] = mapped_column(String(8))
    level: Mapped[str] = mapped_column(String(12))
    score: Mapped[int | None]
    probability: Mapped[float | None]
    scores: Mapped[dict]  # the score of each of the three models
    why_insufficient: Mapped[str | None] = mapped_column(String(20))
    points: Mapped[int]
    warned: Mapped[bool]
    recommendation: Mapped[str] = mapped_column(String(20))

    model: Mapped[str] = mapped_column(String(10))
    low: Mapped[float]
    high: Mapped[float]
    model_version: Mapped[str] = mapped_column(ForeignKey("model_versions.version"))
    ruleset_version: Mapped[str] = mapped_column(ForeignKey("ruleset_revisions.version"))

    decision: Mapped[str] = mapped_column(String(10), server_default="pending")  # what the person decided
    note: Mapped[str | None] = mapped_column(String(500))

    sample: Mapped[SampleMessage | None] = relationship()
