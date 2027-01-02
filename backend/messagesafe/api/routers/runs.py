"""Simulations: replay messages with chosen settings, compare two runs, repeat over many seeds."""

from dataclasses import replace
from typing import Annotated, Literal

from fastapi import APIRouter, Query, Response
from sqlalchemy import func, select

from ... import simulation as sim
from ...decision import Costs, thresholds_from_costs
from ...textnorm import mask
from .. import audit
from .. import schemas as s
from .. import scoring, simulate
from ..db import Db
from ..errors import ApiError, not_found
from ..export import csv_response
from ..security import Analyst, Viewer
from ..tables import Run, RunItem

router = APIRouter(prefix="/runs", tags=["runs"])


@router.post("", status_code=201)
def create(body: s.RunIn, caller: Analyst, db: Db) -> s.RunOut:
    """Run a simulation on validation messages. The same settings always give the same result."""
    parent = simulate.get_run(db, body.parent_id) if body.parent_id is not None else None
    run = simulate.create_run(db, body, caller.user, parent, mask(body.note).text if body.note else None)
    audit.record(db, caller.user, "run_created", run.code, seed=run.seed, size=run.size, model=run.model, low=run.low, high=run.high)
    db.commit()
    return simulate.runs_out(db, [run], caller.user)[0]


@router.get("")
def runs(caller: Viewer, db: Db, owner: Literal["all", "me", "demo"] = "all", page: Annotated[int, Query(ge=1)] = 1, page_size: Annotated[int, Query(ge=1, le=100)] = 20) -> s.Page[s.RunOut]:
    """All runs, newest first. Runs only contain public UCI messages, so everyone may see them."""
    query = select(Run)
    if owner != "all":  # the demo run that comes with the system has no owner
        query = query.where(Run.owner_id == (caller.user.id if owner == "me" else None))
    total = db.scalar(select(func.count()).select_from(query.subquery()))
    found = list(db.scalars(query.order_by(Run.id.desc()).offset((page - 1) * page_size).limit(page_size)))
    return s.Page(items=simulate.runs_out(db, found, caller.user), total=total, page=page, page_size=page_size)


@router.get("/compare")
def compare(a: int, b: int, caller: Viewer, db: Db) -> s.Comparison:
    """Which messages end up with a different level or recommendation. Both runs must use the same messages."""
    runs = [simulate.get_run(db, a), simulate.get_run(db, b)]
    stored = [db.execute(simulate.items_query(run)).all() for run in runs]
    text = {item.position: (message.label, message.text) for item, message in stored[0]}
    changed = simulate.checked(sim.changed, *[[item for item, _ in items] for items in stored])
    out = simulate.runs_out(db, runs, caller.user)
    costs = Costs(**out[1].settings.costs.model_dump())
    price = lambda x: costs.total(x.summary.missed_spam, x.summary.false_alarms, x.summary.needs_review) / x.summary.messages
    return s.Comparison(a=out[0], b=out[1], cost_a=price(out[0]), cost_b=price(out[1]), differences=[
        s.Difference(position=x.position, msg_id=x.msg_id, label=text[x.position][0], text=text[x.position][1], a=x, b=y) for x, y in changed
    ])


@router.post("/sweep")
def sweep(body: s.SweepIn, caller: Analyst, db: Db) -> s.SweepOut:
    """Repeat the settings with seeds 1, 2, 3, ... to see how much of a result is luck. Nothing is stored."""
    pool = scoring.pool_for(db, scoring.current_revision(db))
    costs = simulate.config_of(body.a).costs
    results = [simulate.checked(sim.sweep, pool, replace(simulate.config_of(x), costs=costs), body.seeds) if x else None for x in (body.a, body.b)]
    return s.SweepOut(seeds=body.seeds, a=results[0], b=results[1])


@router.post("/thresholds")
def thresholds(body: s.ThresholdsIn, caller: Analyst, db: Db) -> s.ThresholdsOut:
    """Suggest thresholds for your costs, and show what other thresholds would cost."""
    pool = scoring.pool_for(db, scoring.current_revision(db))
    costs = Costs(**body.costs.model_dump())
    low, high = (round(x, 4) for x in thresholds_from_costs(costs))
    default = scoring.base_analyzer()
    price = lambda lo, hi: sim.cost_on_pool(pool, body.model, lo, hi, costs)
    grid = [round(i / 50, 2) for i in range(1, 50)]
    curve = [s.CostPoint(threshold=t, low=price(min(t, high), high)["cost_per_message"], high=price(low, max(t, low))["cost_per_message"]) for t in grid]
    cheapest = sim.cheapest_on_pool(pool, body.model, costs, near=(low, high))
    return s.ThresholdsOut(suggested=price(low, high), cheapest=price(*cheapest), default=price(default.low, default.high), no_range=price(0.5, 0.5),
                           without_score=sum(m.probabilities is None for m in pool), curve=curve, messages=len(pool))


@router.get("/{run_id}")
def run(run_id: int, caller: Viewer, db: Db) -> s.RunOut:
    return simulate.runs_out(db, [simulate.get_run(db, run_id)], caller.user)[0]


@router.patch("/{run_id}")
def note(run_id: int, body: s.NoteIn, caller: Analyst, db: Db) -> s.RunOut:
    """Write down what you learned from your own run."""
    run = simulate.get_run(db, run_id)
    if run.owner_id != caller.user.id:
        raise ApiError(403, "not_allowed", "You can only add a note to your own run.")
    run.note = mask(body.note).text or None
    audit.record(db, caller.user, "run_note_saved", run.code)
    db.commit()
    return simulate.runs_out(db, [run], caller.user)[0]


@router.get("/{run_id}/items")
def items(run_id: int, caller: Viewer, db: Db, level: s.Level | None = None, warned: bool | None = None, recommendation: s.Recommendation | None = None,
          page: Annotated[int, Query(ge=1)] = 1, page_size: Annotated[int, Query(ge=1, le=1000)] = 20) -> s.Page[s.RunItemOut]:
    """The messages of a run in the order they arrive."""
    run = simulate.get_run(db, run_id)
    wanted = {"level": level, "warned": warned, "recommendation": recommendation}
    conditions = [getattr(RunItem, k) == v for k, v in wanted.items() if v is not None]
    total = db.scalar(select(func.count()).where(RunItem.run_id == run.id, *conditions).select_from(RunItem))
    found = db.execute(simulate.items_query(run).where(*conditions).offset((page - 1) * page_size).limit(page_size))
    return s.Page(items=[simulate.item_out(*row) for row in found], total=total, page=page, page_size=page_size)


@router.get("/{run_id}/items/{position}")
def item(run_id: int, position: int, caller: Viewer, db: Db) -> s.RunItemDetail:
    """One message of a run with its full explanation."""
    run = simulate.get_run(db, run_id)
    row = db.execute(simulate.items_query(run).where(RunItem.position == position)).one_or_none()
    if row is None:
        raise not_found("Message")
    return s.RunItemDetail(**simulate.item_out(*row), analysis=simulate.explain_item(db, run, row[1]))


@router.get("/{run_id}/export.csv", response_class=Response, responses={200: {"content": {"text/csv": {}}}})
def export(run_id: int, caller: Viewer, db: Db) -> Response:
    """Every message of a run with its result. `msg_id` points to the message in the UCI data."""
    run = simulate.get_run(db, run_id)
    audit.record(db, caller.user, "run_exported", run.code)
    db.commit()
    header = ["run", "seed", "model", "model_version", "ruleset_version", "low_threshold", "high_threshold", "position", "at_seconds", "msg_id",
              "uci_label", "spam_level", "spam_score", "scam_warning", "scam_signs", "recommendation"]
    rows = ([run.code, run.seed, run.model, run.model_version, run.ruleset_version, run.low, run.high, i.position, i.at_seconds, i.msg_id,
             m.label, i.level, i.score, "yes" if i.warned else "no", " ".join(i.signs), i.recommendation] for i, m in db.execute(simulate.items_query(run)))
    return csv_response(f"messagesafe-{run.code}.csv", header, rows)
