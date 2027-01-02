"""Create or update the tables, then load versions, samples, simulation messages and demo accounts.

Safe to run again: it updates what came with the project and never touches what users created.

Run: python -m messagesafe.api.seed
"""

import json

from alembic import command
from alembic.config import Config
from sqlalchemy import select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.exc import OperationalError
from sqlalchemy.orm import Session

from ..dataset_info import DATASET_VERSION
from ..paths import ARTIFACTS_DIR, PROCESSED_DIR, ROOT
from ..samples import load_samples
from . import schemas, scoring, simulate
from .db import get_engine
from .security import hash_password, password_matches
from .settings import get_settings
from .tables import DatasetVersion, Message, ModelVersion, RulesetRevision, Run, SampleMessage, User

DEMO_USERS = {"viewer": "Demo Viewer", "analyst": "Demo Analyst", "admin": "Demo Admin"}


def alembic_config() -> Config:
    return Config(str(ROOT / "backend" / "alembic.ini"))


def _json(path) -> dict | list:
    return json.loads(path.read_text(encoding="utf-8"))


def seed(db: Session) -> None:
    db.merge(DatasetVersion(version=DATASET_VERSION, manifest=_json(PROCESSED_DIR / f"{DATASET_VERSION}.manifest.json")))
    db.flush()

    folder = ARTIFACTS_DIR / scoring.MODEL_VERSION
    report = {"metrics": _json(folder / "metrics.json"), "timing": _json(folder / "timing.json"),
              "rules": _json(folder / "rules_report.json"), "studies": _json(ARTIFACTS_DIR / "studies" / "phase1.json")}
    metrics = report["metrics"]
    db.merge(ModelVersion(version=scoring.MODEL_VERSION, dataset_version=metrics["dataset_version"], default_model=metrics["default_model"],
                          low=metrics["thresholds"]["low"], high=metrics["thresholds"]["high"], report=report))

    messages = [{"id": m["msg_id"], "label": m["label"], "text": m["text"], "dataset_version": DATASET_VERSION} for m in _json(PROCESSED_DIR / "simulation_pool.json")]
    statement = insert(Message)
    db.execute(statement.on_conflict_do_update(index_elements=["id"], set_={"label": statement.excluded.label, "text": statement.excluded.text}), messages)

    for sample in load_samples():
        db.merge(SampleMessage(**vars(sample)))

    for username, name in DEMO_USERS.items():
        user = db.scalar(select(User).where(User.username == username))
        if user is None:
            db.add(User(username=username, name=name, role=username, password_hash=hash_password(get_settings().demo_password)))
        elif not password_matches(user.password_hash, get_settings().demo_password):
            user.password_hash = hash_password(get_settings().demo_password)

    # A new rule file becomes the newest version. Cases and runs keep the version they were made with, and
    # a new demo run shows what the new rules do.
    rules = scoring.base_analyzer().rules.version
    if db.scalar(select(RulesetRevision.id).where(RulesetRevision.version == rules)) is None:
        db.add(RulesetRevision(version=rules, settings={}, note="Rules that come with the system"))
        db.flush()
        simulate.create_run(db, schemas.RunSettings(), owner=None, note="Demo run that comes with the system")
    db.commit()


def main() -> None:
    try:
        command.upgrade(alembic_config(), "head")
    except OperationalError as error:
        raise SystemExit(f"Cannot use the database. Is it running (make db)?\n{error.orig}") from None
    with Session(get_engine()) as db:
        seed(db)
    print(f"Database ready. Accounts: {', '.join(DEMO_USERS)}. Password: see DEMO_PASSWORD in .env")


if __name__ == "__main__":
    main()
