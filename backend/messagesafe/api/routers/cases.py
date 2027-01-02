"""Saved cases. Everyone sees only their own, including admins."""

from datetime import UTC, datetime
from typing import Annotated

from fastapi import APIRouter, Query, Response
from sqlalchemy import delete, func, select
from sqlalchemy.orm import Session, joinedload

from ...textnorm import mask
from .. import audit
from .. import schemas as s
from .. import scoring
from ..db import Db
from ..errors import not_found
from ..export import csv_response
from ..security import Viewer
from ..tables import Case, Message, Run, RunItem, SampleMessage, User

router = APIRouter(tags=["cases"])


def _mine(user: User):
    return select(Case).options(joinedload(Case.sample)).where(Case.owner_id == user.id)


def _get(db: Session, user: User, case_id: int) -> Case:
    case = db.scalar(_mine(user).where(Case.id == case_id))
    if case is None:  # also when it belongs to someone else, so nobody can probe which cases exist
        raise not_found("Case")
    return case


def _code(case: Case) -> str:
    return f"MSG-{case.id:03d}"


def _out(case: Case) -> dict:
    same = ("id", "created_at", "updated_at", "text", "language", "level", "score", "warned", "points", "recommendation", "decision", "note", "sample_id", "run_id")
    return {**{f: getattr(case, f) for f in same}, "code": _code(case), "run_code": case.run_id and f"RUN-{case.run_id:03d}",
            "made_up": case.sample is not None and case.sample.source == "made_up"}


def _detail(case: Case) -> s.CaseDetail:
    return s.CaseDetail(**_out(case), analysis=scoring.case_analysis(case))


@router.post("/cases", status_code=201)
def save(body: s.CaseIn, caller: Viewer, db: Db) -> s.CaseDetail:
    """Save a message as a case.

    The server analyzes the message itself, so the app cannot change the saved score. Phone numbers, links,
    emails, codes and most passwords are masked before anything is stored. Names and home addresses are not.
    """
    rules = scoring.current_revision(db)
    analyzer, model, msg_id, text = scoring.analyzer_for(rules), body.model, None, body.text
    if body.sample_id is not None:
        sample = db.get(SampleMessage, body.sample_id)
        if sample is None:
            raise not_found("Sample")
        text, msg_id = sample.text, sample.msg_id
    elif body.run_id is not None:
        run, item = db.get(Run, body.run_id), db.get(RunItem, (body.run_id, body.position))
        if run is None or item is None:
            raise not_found("Message")
        rules = scoring.revision(db, run.ruleset_version)
        analyzer = scoring.analyzer_for(rules).adjusted(low=run.low, high=run.high)
        text, msg_id, model = db.get(Message, item.msg_id).text, item.msg_id, run.model

    a, masked = analyzer.analyze(text, model), mask(text)
    case = Case(
        owner_id=caller.user.id, sample_id=body.sample_id, run_id=body.run_id, msg_id=msg_id,
        text=masked.text, phrases=scoring.stored_phrases(a, masked), signs=scoring.stored_signs(a, masked),
        language=a.language, level=a.spam.level, score=a.spam.score, probability=a.spam.probability, scores=scoring.scores(analyzer, a),
        why_insufficient=a.spam.why_insufficient, points=a.warnings.points, warned=a.warnings.active, recommendation=a.recommendation,
        model=a.model, low=analyzer.low, high=analyzer.high, model_version=a.model_version, ruleset_version=a.ruleset_version,
        decision=body.decision, note=mask(body.note).text if body.note else None,
    )
    db.add(case)
    db.flush()
    audit.record(db, caller.user, "case_saved", _code(case), source="sample" if body.sample_id else "run" if body.run_id else "typed", decision=body.decision)
    db.commit()
    return _detail(case)


@router.get("/cases")
def cases(caller: Viewer, db: Db, level: s.Level | None = None, warned: bool | None = None, language: s.Language | None = None,
          decision: s.Decision | None = None, page: Annotated[int, Query(ge=1)] = 1, page_size: Annotated[int, Query(ge=1, le=100)] = 20) -> s.Page[s.CaseOut]:
    """Your cases, newest first."""
    wanted = {"level": level, "warned": warned, "language": language, "decision": decision}
    query = _mine(caller.user).filter_by(**{k: v for k, v in wanted.items() if v is not None})
    total = db.scalar(select(func.count()).select_from(query.with_only_columns(Case.id).order_by(None).subquery()))
    found = db.scalars(query.order_by(Case.id.desc()).offset((page - 1) * page_size).limit(page_size))
    return s.Page(items=[_out(c) for c in found], total=total, page=page, page_size=page_size)


@router.get("/cases/summary")
def summary(caller: Viewer, db: Db) -> s.CaseSummary:
    count = lambda *conditions: func.count().filter(*conditions)
    row = db.execute(select(
        func.count().label("total"), count(Case.level == "high").label("spam_signals"),
        count(Case.level.in_(("uncertain", "insufficient"))).label("needs_review"),
        count(Case.warned).label("scam_warnings"), count(Case.decision == "pending").label("pending"),
    ).where(Case.owner_id == caller.user.id)).one()
    return s.CaseSummary(**row._mapping)


@router.get("/cases/export.csv", response_class=Response, responses={200: {"content": {"text/csv": {}}}})
def export(caller: Viewer, db: Db) -> Response:
    """The decision log of your cases. Message text is left out on purpose."""
    found = db.scalars(_mine(caller.user).order_by(Case.id)).all()
    audit.record(db, caller.user, "cases_exported", count=len(found))
    db.commit()
    header = ["case", "saved_at", "updated_at", "source", "language", "spam_level", "spam_score", "scam_warning", "scam_signs", "recommendation",
              "decision", "reason", "run", "model", "model_version", "ruleset_version", "low_threshold", "high_threshold"]
    rows = ([_code(c), c.created_at.isoformat(timespec="seconds"), c.updated_at.isoformat(timespec="seconds"),
             "made-up sample" if c.sample and c.sample.source == "made_up" else c.msg_id or "typed", c.language, c.level, c.score,
             "yes" if c.warned else "no", " ".join(x["id"] for x in c.signs), c.recommendation, c.decision, c.note,
             c.run_id and f"RUN-{c.run_id:03d}", c.model, c.model_version, c.ruleset_version, c.low, c.high] for c in found)
    return csv_response("messagesafe-cases.csv", header, rows)


@router.get("/cases/{case_id}")
def case(case_id: int, caller: Viewer, db: Db) -> s.CaseDetail:
    return _detail(_get(db, caller.user, case_id))


@router.patch("/cases/{case_id}")
def update(case_id: int, body: s.CasePatch, caller: Viewer, db: Db) -> s.CaseDetail:
    """Record what you decided and why."""
    case = _get(db, caller.user, case_id)
    if "decision" in body.model_fields_set and body.decision is not None:
        case.decision = body.decision
    if "note" in body.model_fields_set:
        case.note = mask(body.note).text if body.note else None
    case.updated_at = datetime.now(UTC)
    audit.record(db, caller.user, "case_updated", _code(case), decision=case.decision)
    db.commit()
    return _detail(case)


@router.post("/cases/{case_id}/clear")
def clear(case_id: int, caller: Viewer, db: Db) -> s.CaseDetail:
    """Remove the message text for good. The score, the decision and the reason stay."""
    case = _get(db, caller.user, case_id)
    case.text, case.phrases, case.signs = None, [], [{**x, "spans": []} for x in case.signs]
    case.updated_at = datetime.now(UTC)
    audit.record(db, caller.user, "case_cleared", _code(case))
    db.commit()
    return _detail(case)


@router.delete("/cases/{case_id}", status_code=204)
def remove(case_id: int, caller: Viewer, db: Db) -> None:
    case = _get(db, caller.user, case_id)
    audit.record(db, caller.user, "case_deleted", _code(case))
    db.delete(case)
    db.commit()


@router.post("/reset")
def reset(caller: Viewer, db: Db) -> s.Deleted:
    """Delete all your cases and all your runs, to start a demo from the beginning."""
    cases = db.execute(delete(Case).where(Case.owner_id == caller.user.id)).rowcount
    runs = db.execute(delete(Run).where(Run.owner_id == caller.user.id)).rowcount
    audit.record(db, caller.user, "demo_reset", cases=cases, runs=runs)
    db.commit()
    return s.Deleted(cases=cases, runs=runs)
