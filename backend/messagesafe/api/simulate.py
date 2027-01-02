"""Store simulation runs and read them back."""

import time

from sqlalchemy import func, insert, select
from sqlalchemy.orm import Session

from .. import simulation as sim
from ..decision import Costs
from . import schemas as s
from . import scoring
from .errors import ApiError, not_found
from .tables import Message, Run, RunItem, User


def config_of(settings: s.RunSettings) -> sim.RunConfig:
    return sim.RunConfig(**settings.model_dump(exclude={"costs", "parent_id", "note"}), costs=Costs(**settings.costs.model_dump()))


def checked(action, *args):
    """Run a simulation function and turn "this is not possible" into a normal error answer."""
    try:
        return action(*args)
    except ValueError as error:
        raise ApiError(422, "not_possible", str(error)) from None


def create_run(db: Session, settings: s.RunSettings, owner: User | None, parent: Run | None = None, note: str | None = None) -> Run:
    rules = scoring.current_revision(db)
    pool = scoring.pool_for(db, rules)
    config = config_of(settings)
    started = time.perf_counter()
    items, summary = checked(sim.run, pool, config)
    duration = (time.perf_counter() - started) * 1000
    run = Run(
        owner_id=owner and owner.id, parent_id=parent and parent.id, note=note or None,
        seed=config.seed, size=config.size, spam_rate=config.spam_rate, model=config.model, low=config.low, high=config.high,
        cost_missed_spam=config.costs.missed_spam, cost_false_alarm=config.costs.false_alarm, cost_manual_review=config.costs.manual_review,
        model_version=scoring.MODEL_VERSION, ruleset_version=rules.version,
        summary=summary, fingerprint=sim.fingerprint(items), duration_ms=round(duration, 2),
    )
    db.add(run)
    db.flush()
    db.execute(insert(RunItem), [{"run_id": run.id, **{k: v for k, v in vars(item).items() if k != "label"}} for item in items])
    return run


def get_run(db: Session, run_id: int) -> Run:
    return db.get(Run, run_id) or _missing_run()


def _missing_run():
    raise not_found("Run")


def settings_of(run: Run) -> s.RunSettings:
    costs = s.CostsIn(missed_spam=run.cost_missed_spam, false_alarm=run.cost_false_alarm, manual_review=run.cost_manual_review)
    return s.RunSettings(seed=run.seed, size=run.size, spam_rate=run.spam_rate, model=run.model, low=run.low, high=run.high, costs=costs)


def runs_out(db: Session, runs: list[Run], user: User) -> list[s.RunOut]:
    first = dict(db.execute(select(Run.fingerprint, func.min(Run.id)).where(Run.fingerprint.in_({r.fingerprint for r in runs})).group_by(Run.fingerprint)).all())
    dataset_version = scoring.base_analyzer().models["logreg"].dataset_version
    return [
        s.RunOut(
            id=r.id, code=r.code, created_at=r.created_at, owner=r.owner and r.owner.name, mine=r.owner_id == user.id,
            parent_code=r.parent_id and f"RUN-{r.parent_id:03d}", settings=settings_of(r),
            versions=s.VersionsOut(model=r.model, model_version=r.model_version, dataset_version=dataset_version, ruleset_version=r.ruleset_version),
            summary=r.summary, fingerprint=r.fingerprint, duration_ms=r.duration_ms, note=r.note,
            same_result_as=f"RUN-{first[r.fingerprint]:03d}" if first[r.fingerprint] != r.id else None,
        )
        for r in runs
    ]


def items_query(run: Run):
    return select(RunItem, Message).join(Message, RunItem.msg_id == Message.id).where(RunItem.run_id == run.id).order_by(RunItem.position)


def item_out(item: RunItem, message: Message) -> dict:
    return {**{c: getattr(item, c) for c in ("position", "at_seconds", "msg_id", "language", "level", "score", "warned", "points", "signs", "recommendation")},
            "text": message.text, "label": message.label}


def explain_item(db: Session, run: Run, message: Message) -> s.AnalysisOut:
    """Work out the explanation again with the settings of the run. Nothing is estimated or stored."""
    analyzer = scoring.analyzer_for(scoring.revision(db, run.ruleset_version)).adjusted(low=run.low, high=run.high)
    return scoring.analysis_out(analyzer, analyzer.analyze(message.text, run.model))
