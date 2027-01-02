"""Quality measures. Spam is the positive class, y = 1."""

import numpy as np

from .decision import Costs


def rates(tn, fp, fn, tp) -> dict:
    """Metrics from a confusion matrix. Accepts single numbers or arrays (used by the bootstrap)."""
    with np.errstate(divide="ignore", invalid="ignore"):
        result = {
            "macro_f1": (2 * tp / (2 * tp + fp + fn) + 2 * tn / (2 * tn + fp + fn)) / 2,
            "precision": np.nan_to_num(np.divide(tp, tp + fp)),
            "recall": np.divide(tp, tp + fn),
            "fpr": np.divide(fp, fp + tn),  # share of ham messages wrongly flagged as spam
        }
    return result


def confusion(y: np.ndarray, flagged: np.ndarray, weights: np.ndarray | None = None) -> tuple:
    w = np.ones(len(y)) if weights is None else weights
    return tuple((w * cell).sum(axis=-1) for cell in (
        (y == 0) & ~flagged, (y == 0) & flagged, (y == 1) & ~flagged, (y == 1) & flagged))


def point_metrics(y: np.ndarray, flagged: np.ndarray) -> dict:
    cells = confusion(y, flagged)
    return {
        **{k: float(v) for k, v in rates(*cells).items()},
        "accuracy": float((cells[0] + cells[3]) / len(y)),
        "confusion": dict(zip(("tn", "fp", "fn", "tp"), map(int, cells))),
    }


def calibration(y: np.ndarray, p: np.ndarray, bins: int = 10) -> dict:
    """Compare predicted probabilities with the actual spam rate in each score bin."""
    index = np.minimum((p * bins).astype(int), bins - 1)
    groups = [(p[index == i].mean(), y[index == i].mean(), int((index == i).sum())) for i in range(bins) if (index == i).any()]
    return {
        "brier": float(np.mean((p - y) ** 2)),
        "ece": float(sum(abs(pred - real) * n for pred, real, n in groups) / len(y)),
        "bins": [{"predicted": float(a), "observed": float(b), "count": n} for a, b, n in groups],
    }


def threshold_curve(y: np.ndarray, p: np.ndarray) -> list[dict]:
    steps = np.round(np.arange(0.02, 1.0, 0.02), 2)
    return [{"threshold": float(t), **{k: float(v) for k, v in rates(*confusion(y, p >= t)).items()}} for t in steps]


def bands(y: np.ndarray, p: np.ndarray, low: float, high: float) -> dict:
    """How many messages fall into each level for the two thresholds."""
    masks = {"low": p <= low, "uncertain": (p > low) & (p < high), "high": (p >= high) & (p > low)}
    return {name: {"ham": int((m & (y == 0)).sum()), "spam": int((m & (y == 1)).sum())} for name, m in masks.items()}


def average_cost(y: np.ndarray, p: np.ndarray, low: float, high: float, costs: Costs) -> float:
    b = bands(y, p, low, high)
    total = (b["low"]["spam"] * costs.missed_spam + b["high"]["ham"] * costs.false_alarm
             + (b["uncertain"]["ham"] + b["uncertain"]["spam"]) * costs.manual_review)
    return total / len(y)


def bootstrap(y: np.ndarray, flagged: dict[str, np.ndarray], clusters: np.ndarray, reference: str,
              repeats: int = 2000, seed: int = 42) -> dict:
    """95% confidence intervals.

    Resampling is done by cluster, because messages in a cluster are near-copies and not independent.
    All models share the same resamples, so each can be compared pairwise with the reference model.
    """
    ids, member = np.unique(clusters, return_inverse=True)
    draws = np.random.default_rng(seed).multinomial(len(ids), np.full(len(ids), 1 / len(ids)), size=repeats)
    weights = draws[:, member].astype(float)
    samples = {name: rates(*confusion(y, f, weights)) for name, f in flagged.items()}
    interval = lambda v: [float(x) for x in np.percentile(v, [2.5, 97.5])]
    return {
        name: {
            "ci95": {metric: interval(values) for metric, values in s.items()},
            "macro_f1_minus_default_ci95": interval(s["macro_f1"] - samples[reference]["macro_f1"]),
        }
        for name, s in samples.items()
    }
