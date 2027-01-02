"""Replay a stream of messages against one set of decision settings.

The messages come from the validation split, never from test: trying out thresholds on the test set
would make the final numbers look better than they are.

The same settings always give the same run. So a run can be repeated exactly, and two runs over the
same messages can be compared one message at a time.
"""

import hashlib
import json
import random
import statistics
from dataclasses import asdict, dataclass, field, replace

from .analyze import Analyzer
from .decision import RECOMMENDATIONS, Costs, shown_score, spam_level

MEAN_GAP_SECONDS = 90  # simulated time between two messages, on average


@dataclass(frozen=True)
class Judged:
    """What the system knows about a message before any threshold is applied."""

    msg_id: str
    label: str  # "ham" or "spam"
    language: str
    probabilities: dict[str, float] | None  # for each model, None without enough evidence
    points: int
    warned: bool
    signs: list[str]


@dataclass(frozen=True)
class RunConfig:
    seed: int = 42
    size: int = 160
    spam_rate: float = 0.12
    model: str = "logreg"
    low: float = 0.1
    high: float = 0.9
    costs: Costs = field(default_factory=Costs)


@dataclass(frozen=True)
class Item:
    position: int
    at_seconds: int
    msg_id: str
    label: str
    language: str
    level: str
    score: int | None
    warned: bool
    points: int
    signs: list[str]
    recommendation: str


def judge(analyzer: Analyzer, msg_id: str, label: str, text: str) -> Judged:
    result = analyzer.analyze(text)
    enough = result.spam.score is not None
    return Judged(
        msg_id, label, result.language,
        {key: model.score(text).probability for key, model in analyzer.models.items()} if enough else None,
        result.warnings.points, result.warnings.active, [s.id for s in result.warnings.signs],
    )


def draw(pool: list[Judged], config: RunConfig) -> list[tuple[int, Judged]]:
    """Pick the messages and their arrival times. Depends only on the seed, the size and the spam rate."""
    rng = random.Random(config.seed)
    spam = [m for m in pool if m.label == "spam"]
    ham = [m for m in pool if m.label == "ham"]
    n_spam = round(config.size * config.spam_rate)
    if n_spam > len(spam) or config.size - n_spam > len(ham):
        raise ValueError(f"This run needs {n_spam} spam and {config.size - n_spam} ham messages, but only {len(spam)} spam and {len(ham)} ham are available.")
    chosen = rng.sample(spam, n_spam) + rng.sample(ham, config.size - n_spam)
    rng.shuffle(chosen)
    clock, stream = 0.0, []
    for message in chosen:
        clock += rng.expovariate(1 / MEAN_GAP_SECONDS)
        stream.append((round(clock), message))
    return stream


def level_of(message: Judged, model: str, low: float, high: float) -> str:
    return "insufficient" if message.probabilities is None else spam_level(message.probabilities[model], low, high)


def run(pool: list[Judged], config: RunConfig) -> tuple[list[Item], dict]:
    items = []
    for position, (at, m) in enumerate(draw(pool, config), start=1):
        level = level_of(m, config.model, config.low, config.high)
        score = shown_score(m.probabilities[config.model]) if m.probabilities else None
        items.append(Item(position, at, m.msg_id, m.label, m.language, level, score, m.warned, m.points, m.signs, RECOMMENDATIONS[level, m.warned]))
    return items, summarize(items, config.costs)


def summarize(items: list[Item], costs: Costs) -> dict:
    count = lambda level, label=None: sum(i.level == level and label in (None, i.label) for i in items)
    spam, ham = sum(i.label == "spam" for i in items), sum(i.label == "ham" for i in items)
    missed, false_alarms, review = count("low", "spam"), count("high", "ham"), count("uncertain") + count("insufficient")
    cost = costs.total(missed, false_alarms, review)
    return {
        "messages": len(items), "spam": spam, "ham": ham,
        "levels": {level: count(level) for level in ("low", "uncertain", "high", "insufficient")},
        "spam_signals": count("high"),
        "needs_review": review,
        "scam_warnings": sum(i.warned for i in items),
        "spam_caught": count("high", "spam"),
        "missed_spam": missed,
        "false_alarms": false_alarms,
        "false_alarm_rate": false_alarms / ham if ham else 0.0,
        "cost": cost, "cost_per_message": cost / len(items),
    }


def fingerprint(items: list[Item]) -> str:
    """A short code for the full result. Two runs with the same code gave the same result for every message."""
    return hashlib.sha256(json.dumps([asdict(i) for i in items], sort_keys=True).encode()).hexdigest()[:16]


def changed(a: list[Item], b: list[Item]) -> list[tuple[Item, Item]]:
    """Messages that end up with a different level or recommendation. Both runs must use the same messages."""
    if [i.msg_id for i in a] != [i.msg_id for i in b]:
        raise ValueError("These runs use different messages. Compare runs with the same seed, size and spam rate.")
    return [(x, y) for x, y in zip(a, b) if (x.level, x.recommendation) != (y.level, y.recommendation)]


SWEEP_MEASURES = ("spam_signals", "needs_review", "missed_spam", "false_alarms", "scam_warnings", "cost_per_message")


def sweep(pool: list[Judged], config: RunConfig, seeds: int) -> dict:
    """Repeat a run with many seeds, to separate the effect of the settings from luck."""
    summaries = [run(pool, replace(config, seed=seed))[1] for seed in range(1, seeds + 1)]
    result = {}
    for measure in SWEEP_MEASURES:
        values = [s[measure] for s in summaries]
        result[measure] = {"mean": statistics.fmean(values), "sd": statistics.stdev(values), "min": min(values), "max": max(values), "values": values}
    return result


def cost_on_pool(pool: list[Judged], model: str, low: float, high: float, costs: Costs) -> dict:
    """What a pair of thresholds would cost on every available message."""
    levels = [(level_of(m, model, low, high), m.label) for m in pool]
    missed, false_alarms = levels.count(("low", "spam")), levels.count(("high", "ham"))
    review = sum(level in ("uncertain", "insufficient") for level, _ in levels)
    return {"low": low, "high": high, "missed_spam": missed, "false_alarms": false_alarms, "needs_review": review,
            "cost_per_message": costs.total(missed, false_alarms, review) / len(pool)}


def cheapest_on_pool(pool: list[Judged], model: str, costs: Costs, near: tuple[float, float]) -> tuple[float, float]:
    """The pair of whole-number thresholds that costs least on these messages. Ties go to the pair closest to `near`.

    This fits these particular messages, so part of its advantage is luck.
    """
    scored = [(m.probabilities[model], m.label) for m in pool if m.probabilities]
    steps = [i / 100 for i in range(101)]
    below = [(sum(p <= t for p, _ in scored), sum(p <= t and label == "spam" for p, label in scored)) for t in steps]
    above = [(sum(p >= t for p, _ in scored), sum(p >= t and label == "ham" for p, label in scored)) for t in steps]
    options = [
        (costs.total(below[i][1], above[j][1], len(scored) - below[i][0] - above[j][0]), abs(steps[i] - near[0]) + abs(steps[j] - near[1]), steps[i], steps[j])
        for i in range(101) for j in range(i + 1, 101)
    ]
    return min(options)[2:]
