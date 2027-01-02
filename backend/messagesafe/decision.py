"""Turn the two results into a recommendation.

The spam level and the scam warning stay separate all the way. They only meet in the table below,
which picks an action and never changes either result.
"""

from dataclasses import dataclass


@dataclass(frozen=True)
class Costs:
    """Relative costs. Default: one mistake costs 10 times as much as reviewing one message by hand."""

    missed_spam: float = 10.0
    false_alarm: float = 10.0
    manual_review: float = 1.0

    def total(self, missed_spam: int, false_alarms: int, reviews: int) -> float:
        return missed_spam * self.missed_spam + false_alarms * self.false_alarm + reviews * self.manual_review


def thresholds_from_costs(costs: Costs) -> tuple[float, float]:
    """The two thresholds (low, high) that minimize the expected cost.

    For a message with spam probability p:
      - treating it as ham has an expected cost of p * missed_spam
      - treating it as spam has an expected cost of (1 - p) * false_alarm
      - sending it to manual review always costs manual_review
    Picking the cheapest option gives the formula below. It only holds when the probabilities are
    calibrated, which is why training also measures the calibration error.
    """
    low = costs.manual_review / costs.missed_spam
    high = 1 - costs.manual_review / costs.false_alarm
    if low >= high:  # review costs more than guessing, so there is no review band
        cut = costs.false_alarm / (costs.false_alarm + costs.missed_spam)
        return cut, cut
    return low, high


def spam_level(probability: float, low: float, high: float) -> str:
    if probability <= low:
        return "low"
    return "high" if probability >= high else "uncertain"


def shown_score(probability: float) -> int:
    """The 1-99 score shown to users. Never 0 or 100, because the model can always be wrong."""
    return min(99, max(1, round(100 * probability)))


# (spam level, has a scam warning) -> recommendation. The wording is in resources/recommendations.toml.
RECOMMENDATIONS = {
    ("low", False): "no_action",
    ("low", True): "verify_source",
    ("uncertain", False): "review",
    ("uncertain", True): "verify_source",
    ("high", False): "caution",
    ("high", True): "caution_verify",
    ("insufficient", False): "review",
    ("insufficient", True): "verify_source",
}
