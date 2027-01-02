"""Train and compare three models, then export the results.

Run: python -m messagesafe.train

What each split is for:
  train       choose hyperparameters with cross-validation by cluster, then fit and calibrate
  validation  check the two decision thresholds
  test        final scoring only, never used to choose anything
"""

import json
import time
from itertools import product
from pathlib import Path

import numpy as np
import pandas as pd
from joblib import Parallel, delayed
from sklearn.calibration import CalibratedClassifierCV
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.model_selection import StratifiedGroupKFold
from sklearn.naive_bayes import MultinomialNB
from sklearn.pipeline import make_pipeline
from sklearn.svm import LinearSVC

from . import evaluate
from .dataset import load_processed
from .decision import Costs, thresholds_from_costs
from .model import LinearTextModel
from .paths import ARTIFACTS_DIR
from .split import SEED
from .textnorm import phrases

MODEL_VERSION = "v1"
DATASET_VERSION = "uci-sms-v1"


class LogOddsNB(MultinomialNB):
    """Naive Bayes that also returns log-odds, so it is calibrated and explained like the other two."""

    def decision_function(self, x):
        joint = self.predict_joint_log_proba(x)
        return joint[:, 1] - joint[:, 0]


def _grid(**options) -> list[dict]:
    return [dict(zip(options, values)) for values in product(*options.values())]


# class_weight="balanced" and fit_prior=False are two ways to handle class imbalance. The grid holds
# versions with and without them, so the results also show what the handling achieves.
FAMILIES = {
    "nb": ("Naive Bayes", LogOddsNB, {}, _grid(alpha=[0.003, 0.01, 0.03, 0.1, 0.3, 1.0], fit_prior=[True, False])),
    "logreg": ("Logistic Regression", LogisticRegression, {"max_iter": 3000},
               _grid(C=[1.0, 3.0, 10.0, 30.0, 100.0, 300.0], class_weight=[None, "balanced"])),
    "svm": ("Linear SVM", LinearSVC, {"random_state": SEED}, _grid(C=[0.1, 0.3, 1.0, 3.0], class_weight=[None, "balanced"])),
}


def vectorizer() -> TfidfVectorizer:
    return TfidfVectorizer(analyzer=phrases, min_df=2, sublinear_tf=True)


def cluster_folds(y: np.ndarray, clusters: np.ndarray, n: int = 5, seed: int = SEED) -> list:
    return list(StratifiedGroupKFold(n_splits=n, shuffle=True, random_state=seed).split(y, y, clusters))


def _evaluate_fold(texts: np.ndarray, y: np.ndarray, fit: np.ndarray, held_out: np.ndarray) -> dict:
    v = vectorizer()
    x_fit, x_out = v.fit_transform(texts[fit]), v.transform(texts[held_out])
    return {
        (key, i): evaluate.rates(*evaluate.confusion(y[held_out], build(**fixed, **params).fit(x_fit, y[fit]).predict(x_out) == 1))
        for key, (_, build, fixed, grid) in FAMILIES.items()
        for i, params in enumerate(grid)
    }


def search(texts: np.ndarray, y: np.ndarray, clusters: np.ndarray) -> dict:
    """5-fold cross-validation by cluster for every configuration. The highest mean Macro-F1 wins."""
    per_fold = Parallel(n_jobs=5)(delayed(_evaluate_fold)(texts, y, a, b) for a, b in cluster_folds(y, clusters))
    result = {}
    for key, (_, _, _, grid) in FAMILIES.items():
        rows = []
        for i, params in enumerate(grid):
            scores = {m: np.array([fold[key, i][m] for fold in per_fold]) for m in ("macro_f1", "precision", "recall", "fpr")}
            rows.append({"params": params, **{m: round(float(s.mean()), 6) for m, s in scores.items()},
                         "macro_f1_sd": round(float(scores["macro_f1"].std(ddof=1)), 6)})
        result[key] = {"best": max(range(len(rows)), key=lambda i: rows[i]["macro_f1"]), "grid": rows}
    return result


def fit_calibrated(key: str, params: dict, texts: np.ndarray, y: np.ndarray, clusters: np.ndarray) -> CalibratedClassifierCV:
    """Calibrate on out-of-fold predictions (by cluster), then fit the final model on all training data."""
    _, build, fixed, _ = FAMILIES[key]
    pipeline = make_pipeline(vectorizer(), build(**fixed, **params))
    return CalibratedClassifierCV(pipeline, method="sigmoid", ensemble=False, cv=cluster_folds(y, clusters)).fit(texts, y)


def export(key: str, fitted: CalibratedClassifierCV) -> LinearTextModel:
    """Merge TF-IDF, the linear model and the calibration step into one table of weights."""
    inner = fitted.calibrated_classifiers_[0]
    (_, tfidf), (_, classifier) = inner.estimator.steps
    a, b = inner.calibrators[0].a_, inner.calibrators[0].b_  # probability = sigmoid(-(a * score + b))
    if isinstance(classifier, MultinomialNB):
        weights = classifier.feature_log_prob_[1] - classifier.feature_log_prob_[0]
        intercept = classifier.class_log_prior_[1] - classifier.class_log_prior_[0]
    else:
        weights, intercept = classifier.coef_[0], classifier.intercept_[0]
    names = tfidf.get_feature_names_out()
    return LinearTextModel(
        key=key, label=FAMILIES[key][0], version=MODEL_VERSION, dataset_version=DATASET_VERSION,
        bias=round(float(-(a * intercept + b)), 8),
        features={str(n): (round(float(idf), 8), round(float(-a * w), 8)) for n, idf, w in zip(names, tfidf.idf_, weights)},
    )


def evaluate_split(data: pd.DataFrame, low: float, high: float, default: str, costs: Costs) -> dict:
    y = (data["label"] == "spam").to_numpy().astype(int)
    probabilities = {key: data[f"p_{key}"].to_numpy() for key in FAMILIES}
    intervals = evaluate.bootstrap(y, {k: p >= 0.5 for k, p in probabilities.items()}, data["cluster_id"].to_numpy(), default)
    return {
        "messages": len(y), "spam": int(y.sum()),
        "always_ham_baseline": evaluate.point_metrics(y, np.zeros(len(y), dtype=bool)),
        "models": {
            key: {
                **evaluate.point_metrics(y, p >= 0.5), **intervals[key],
                "calibration": evaluate.calibration(y, p),
                "bands": evaluate.bands(y, p, low, high),
                "average_cost": evaluate.average_cost(y, p, low, high, costs),
                "threshold_curve": evaluate.threshold_curve(y, p),
            }
            for key, p in probabilities.items()
        },
    }


def _rounded(value):
    """Round to 6 decimals so that two runs produce identical files."""
    if isinstance(value, dict):
        return {k: _rounded(v) for k, v in value.items()}
    if isinstance(value, list):
        return [_rounded(v) for v in value]
    return round(value, 6) if isinstance(value, float) else value


def run(out_dir: Path) -> tuple[dict, dict]:
    data = load_processed()
    train = data[data["split"] == "train"]
    texts, clusters = train["text"].to_numpy(dtype=object), train["cluster_id"].to_numpy()
    y = (train["label"] == "spam").to_numpy().astype(int)

    started = time.perf_counter()
    cv = search(texts, y, clusters)
    timing = {"search_seconds": time.perf_counter() - started, "models": {}}
    best = {key: cv[key]["grid"][cv[key]["best"]] for key in FAMILIES}
    default = max(FAMILIES, key=lambda key: best[key]["macro_f1"])

    out_dir.mkdir(parents=True, exist_ok=True)
    held_out = data[data["split"] != "train"][["msg_id", "label", "cluster_id", "split", "text"]].reset_index(drop=True)
    for key in FAMILIES:
        started = time.perf_counter()
        model = export(key, fit_calibrated(key, best[key]["params"], texts, y, clusters))
        fit_seconds = time.perf_counter() - started
        model.save(out_dir / f"{key}.json")
        # Score with the exact weight table the API will use, not with the scikit-learn object.
        probabilities, milliseconds = [], []
        for text in held_out["text"]:
            started = time.perf_counter()
            probabilities.append(model.score(text).probability)
            milliseconds.append((time.perf_counter() - started) * 1000)
        held_out[f"p_{key}"] = np.round(probabilities, 8)
        timing["models"][key] = {"fit_seconds": fit_seconds, "features": len(model.features),
                                 "score_ms_p50": float(np.percentile(milliseconds, 50)), "score_ms_p95": float(np.percentile(milliseconds, 95))}

    held_out.drop(columns="text").to_parquet(out_dir / "predictions.parquet", index=False)
    costs = Costs()
    low, high = thresholds_from_costs(costs)
    metrics = _rounded({
        "model_version": MODEL_VERSION, "dataset_version": DATASET_VERSION, "seed": SEED, "default_model": default,
        "labels": {key: family[0] for key, family in FAMILIES.items()},
        "thresholds": {"low": low, "high": high, "costs": costs.__dict__},
        "train": {"messages": len(train), "spam": int(y.sum())},
        "cross_validation": cv,
        "validation": evaluate_split(held_out[held_out["split"] == "validation"], low, high, default, costs),
        "test": evaluate_split(held_out[held_out["split"] == "test"], low, high, default, costs),
    })
    (out_dir / "metrics.json").write_text(json.dumps(metrics, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    (out_dir / "timing.json").write_text(json.dumps(_rounded(timing), indent=1) + "\n", encoding="utf-8")
    return metrics, timing


def print_summary(metrics: dict, timing: dict) -> None:
    default, test = metrics["default_model"], metrics["test"]
    print("Cross-validation on the training set (5 folds, split by cluster)")
    for key, label in metrics["labels"].items():
        best = metrics["cross_validation"][key]["grid"][metrics["cross_validation"][key]["best"]]
        print(f"  {label:<20} Macro-F1 {best['macro_f1']:.4f} ± {best['macro_f1_sd']:.4f}   {best['params']}")
    print(f"\nTest results: {test['messages']} messages, {test['spam']} spam, threshold 0.5")
    print(f"  {'':<20} {'Macro-F1':<24}{'Precision':>10}{'Recall':>8}{'FPR':>10}{'ECE':>11}{'ms/msg':>8}")
    for key, label in metrics["labels"].items():
        r, (lo, hi) = test["models"][key], test["models"][key]["ci95"]["macro_f1"]
        mark = "*" if key == default else " "
        print(f"{mark} {label:<20} {r['macro_f1']:.4f} [{lo:.3f}-{hi:.3f}]   {r['precision']:>10.3f}{r['recall']:>8.3f}"
              f"{r['fpr']:>10.2%}{r['calibration']['ece']:>11.4f}{timing['models'][key]['score_ms_p50']:>8.2f}")
    base = test["always_ham_baseline"]
    print(f"  {'Always ham':<20} {base['macro_f1']:.4f}   (accuracy is still {base['accuracy']:.1%}, so accuracy is not used for comparison)")
    low, high = metrics["thresholds"]["low"], metrics["thresholds"]["high"]
    print(f"\nThresholds {low:.2f} / {high:.2f} with the default model ({metrics['labels'][default]})")
    for name in ("validation", "test"):
        b = metrics[name]["models"][default]["bands"]
        print(f"  {name:<11} Low: {b['low']['ham']} ham, {b['low']['spam']} missed spam | "
              f"Uncertain: {sum(b['uncertain'].values())} messages | High: {b['high']['spam']} spam, {b['high']['ham']} ham flagged by mistake")
    print("\n* default model, chosen by cross-validation, not by test results\nFPR: ham wrongly flagged as spam. ECE: average calibration error.")


def main() -> None:
    out_dir = ARTIFACTS_DIR / MODEL_VERSION
    print_summary(*run(out_dir))
    print(f"Saved to {out_dir}")


if __name__ == "__main__":
    main()
