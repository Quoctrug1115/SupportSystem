"""The scam warning rules. Everyone may read them, admins may change them."""

import tomllib
from functools import lru_cache

from fastapi import APIRouter
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import joinedload

from ...rules import RESOURCES
from .. import audit
from .. import schemas as s
from .. import scoring
from ..db import Db
from ..errors import ApiError
from ..security import Admin, Viewer
from ..tables import RulesetRevision

router = APIRouter(prefix="/rules", tags=["rules"])


@lru_cache
def rule_file() -> dict:
    return tomllib.loads((RESOURCES / "ruleset_v1.toml").read_text(encoding="utf-8"))


def _out(revision: RulesetRevision) -> s.RulesOut:
    rules = []
    for rule in rule_file()["rules"]:
        changed = revision.settings.get(rule["id"], {})
        rules.append(s.RuleOut(
            id=rule["id"], title=rule["title"], reason=rule["reason"], enabled=changed.get("enabled", True),
            weight=changed.get("weight", rule["weight"]), default_weight=rule["weight"], phrases={lang: rule.get(lang, []) for lang in ("en", "vi")},
        ))
    return s.RulesOut(version=revision.version, warning_from=rule_file()["warning_from"], rules=rules)


@router.get("")
def rules(caller: Viewer, db: Db) -> s.RulesOut:
    """The warning signs in use, with the phrases they look for."""
    return _out(scoring.current_revision(db))


@router.put("", responses={409: {"model": s.Problem}})
def change(body: s.RulesIn, caller: Admin, db: Db) -> s.RulesOut:
    """Switch rules on or off, or change their weight. This adds a new version, so earlier cases and runs keep theirs."""
    conflict = ApiError(409, "rules_changed", "Someone else changed the rules in the meantime. Reload and try again.")
    current, defaults = scoring.current_revision(db), {rule["id"]: rule["weight"] for rule in rule_file()["rules"]}
    if body.based_on != current.version:
        raise conflict
    if unknown := body.rules.keys() - defaults.keys():
        raise ApiError(422, "invalid_input", f"Unknown rule: {', '.join(sorted(unknown))}.")
    settings = {**current.settings}
    for rule_id, wanted in body.rules.items():
        settings[rule_id] = ({} if wanted.enabled else {"enabled": False}) | ({} if wanted.weight == defaults[rule_id] else {"weight": wanted.weight})
    settings = {rule_id: changed for rule_id, changed in settings.items() if changed}
    if settings == current.settings:
        raise ApiError(422, "nothing_changed", "These are already the current rules.")
    version = f"{rule_file()['version']}-r{db.scalar(select(func.count(RulesetRevision.id))) + 1}"
    revision = RulesetRevision(version=version, settings=settings, note=body.note, created_by=caller.user.id)
    db.add(revision)
    audit.record(db, caller.user, "rules_changed", version, before=current.version)
    try:
        db.commit()
    except IntegrityError:  # two admins saved at the same moment
        db.rollback()
        raise conflict from None
    return _out(revision)


@router.get("/revisions")
def revisions(caller: Viewer, db: Db) -> list[s.RevisionOut]:
    """Every version of the rules, newest first."""
    found = db.scalars(select(RulesetRevision).options(joinedload(RulesetRevision.author)).order_by(RulesetRevision.id.desc()))
    return [s.RevisionOut(version=r.version, created_at=r.created_at, author=r.author and r.author.name, note=r.note, settings=r.settings) for r in found]
