import json
from dataclasses import replace

import pytest

from messagesafe import simulation as sim
from messagesafe.analyze import Analyzer
from messagesafe.decision import Costs
from messagesafe.paths import PROCESSED_DIR


@pytest.fixture(scope="module")
def pool(messages):
    analyzer = Analyzer.load()
    rows = json.loads((PROCESSED_DIR / "simulation_pool.json").read_text(encoding="utf-8"))
    return [sim.judge(analyzer, r["msg_id"], r["label"], r["text"]) for r in rows]


def test_pool_is_the_validation_split_only(pool, messages):
    split = messages.set_index("msg_id")["split"]
    assert {split[m.msg_id] for m in pool} == {"validation"}
    assert len(pool) == (messages["split"] == "validation").sum()


def test_same_settings_give_the_same_run(pool):
    first, second = sim.run(pool, sim.RunConfig())[0], sim.run(pool, sim.RunConfig())[0]
    assert sim.fingerprint(first) == sim.fingerprint(second)
    assert sim.fingerprint(sim.run(pool, sim.RunConfig(seed=7))[0]) != sim.fingerprint(first)


def test_run_has_the_requested_mix(pool):
    items, summary = sim.run(pool, sim.RunConfig(size=200, spam_rate=0.25))
    assert (summary["messages"], summary["spam"], summary["ham"]) == (200, 50, 150)
    assert len({i.msg_id for i in items}) == 200  # no message twice
    assert [i.at_seconds for i in items] == sorted(i.at_seconds for i in items)


def test_summary_adds_up(pool):
    config = sim.RunConfig(size=300, costs=Costs(7, 3, 2))
    items, s = sim.run(pool, config)
    assert sum(s["levels"].values()) == s["messages"] == 300
    assert s["needs_review"] == s["levels"]["uncertain"] + s["levels"]["insufficient"]
    assert s["spam_signals"] == s["spam_caught"] + s["false_alarms"]
    assert s["cost"] == 7 * s["missed_spam"] + 3 * s["false_alarms"] + 2 * s["needs_review"]


def test_what_if_keeps_the_messages_and_reports_only_real_changes(pool):
    base = sim.RunConfig(size=400)
    a, before = sim.run(pool, base)
    b, after = sim.run(pool, replace(base, low=0.5, high=0.5))
    differences = sim.changed(a, b)
    assert differences and all(x.msg_id == y.msg_id and x.level != y.level for x, y in differences)
    assert after["levels"]["uncertain"] == 0 < before["levels"]["uncertain"]
    assert sim.changed(a, a) == []


def test_runs_over_different_messages_cannot_be_compared(pool):
    with pytest.raises(ValueError, match="different messages"):
        sim.changed(sim.run(pool, sim.RunConfig(seed=1))[0], sim.run(pool, sim.RunConfig(seed=2))[0])


def test_impossible_mix_is_refused(pool):
    with pytest.raises(ValueError, match="only 119 spam"):
        sim.run(pool, sim.RunConfig(size=500, spam_rate=0.5))


def test_sweep_matches_single_runs(pool):
    result = sim.sweep(pool, sim.RunConfig(), seeds=5)
    assert result["needs_review"]["values"] == [sim.run(pool, sim.RunConfig(seed=s))[1]["needs_review"] for s in range(1, 6)]
    assert result["needs_review"]["min"] <= result["needs_review"]["mean"] <= result["needs_review"]["max"]


def test_cheapest_thresholds_really_are_the_cheapest(pool):
    costs = Costs(missed_spam=30, false_alarm=10, manual_review=1)
    low, high = sim.cheapest_on_pool(pool, "logreg", costs, near=(0.03, 0.9))
    best = sim.cost_on_pool(pool, "logreg", low, high, costs)["cost_per_message"]
    others = [sim.cost_on_pool(pool, "logreg", a / 100, b / 100, costs)["cost_per_message"] for a in range(0, 50, 3) for b in range(50, 101, 3)]
    assert best <= min(others)


def test_review_band_is_cheaper_than_no_review_on_the_pool(pool):
    with_review = sim.cost_on_pool(pool, "logreg", 0.1, 0.9, Costs())
    without = sim.cost_on_pool(pool, "logreg", 0.5, 0.5, Costs())
    assert with_review["cost_per_message"] < without["cost_per_message"]
