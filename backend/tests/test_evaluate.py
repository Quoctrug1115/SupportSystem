import numpy as np
import pytest
from sklearn import metrics as sk

from messagesafe import evaluate
from messagesafe.decision import Costs, spam_level, thresholds_from_costs


@pytest.fixture
def scored():
    rng = np.random.default_rng(0)
    y = (rng.random(400) < 0.2).astype(int)
    return y, np.clip(0.55 * y + rng.random(400) * 0.6, 0, 1)


def test_metrics_match_scikit_learn(scored):
    y, p = scored
    m = evaluate.point_metrics(y, p >= 0.5)
    assert m["macro_f1"] == pytest.approx(sk.f1_score(y, p >= 0.5, average="macro"))
    assert m["precision"] == pytest.approx(sk.precision_score(y, p >= 0.5))
    assert m["recall"] == pytest.approx(sk.recall_score(y, p >= 0.5))
    c = m["confusion"]
    assert [[c["tn"], c["fp"]], [c["fn"], c["tp"]]] == sk.confusion_matrix(y, p >= 0.5).tolist()
    assert m["fpr"] == pytest.approx(c["fp"] / (c["fp"] + c["tn"]))


def test_bands_cover_every_message_once(scored):
    y, p = scored
    for low, high in ((0.1, 0.9), (0.5, 0.5)):
        b = evaluate.bands(y, p, low, high)
        assert sum(sum(v.values()) for v in b.values()) == len(y)


def test_bootstrap_interval_contains_the_estimate(scored):
    y, p = scored
    result = evaluate.bootstrap(y, {"a": p >= 0.5, "b": p >= 0.7}, np.arange(len(y)), reference="a", repeats=500)
    low, high = result["a"]["ci95"]["macro_f1"]
    assert low < evaluate.point_metrics(y, p >= 0.5)["macro_f1"] < high
    assert result["a"]["macro_f1_minus_default_ci95"] == [0.0, 0.0]


def test_default_thresholds():
    assert thresholds_from_costs(Costs()) == pytest.approx((0.1, 0.9))


@pytest.mark.parametrize("costs", [Costs(), Costs(5, 20, 1), Costs(20, 5, 2), Costs(2, 2, 3), Costs(1, 9, 1)])
def test_thresholds_always_pick_the_cheapest_option(costs):
    """Scan every probability and compare with brute force: work out all three costs, take the lowest."""
    low, high = thresholds_from_costs(costs)
    for p in np.linspace(0, 1, 201):
        options = {"low": p * costs.missed_spam, "uncertain": costs.manual_review, "high": (1 - p) * costs.false_alarm}
        assert options[spam_level(p, low, high)] == pytest.approx(min(options.values()))
