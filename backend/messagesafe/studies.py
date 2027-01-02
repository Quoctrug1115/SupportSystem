"""Three supporting experiments for the report. Run: python -m messagesafe.studies

1. Random split or split by content cluster: how much does a random split flatter the results?
2. Clustering threshold 0.5 / 0.6 / 0.7: do the conclusions depend on the threshold?
3. Word features or words + characters: how much does the easy-to-explain version give up?
"""

import json

import numpy as np
from joblib import Parallel, delayed
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.model_selection import StratifiedGroupKFold, StratifiedKFold
from sklearn.pipeline import make_pipeline, make_union

from . import evaluate
from .dataset import load_processed, load_raw
from .paths import ARTIFACTS_DIR
from .split import near_duplicate_clusters
from .textnorm import normalize
from .train import MODEL_VERSION, vectorizer

SEEDS = range(1, 11)


def _with_characters():
    return make_union(vectorizer(), TfidfVectorizer(preprocessor=normalize, analyzer="char_wb", ngram_range=(3, 5), min_df=3, sublinear_tf=True))


def _one_run(texts, y, clusters, seed, params, features=vectorizer) -> dict:
    """5-fold cross-validation. clusters=None means a random split."""
    splitter = StratifiedKFold if clusters is None else StratifiedGroupKFold
    flagged = np.zeros(len(y), dtype=bool)
    for fit, out in splitter(5, shuffle=True, random_state=seed).split(y, y, clusters):
        model = make_pipeline(features(), LogisticRegression(max_iter=3000, **params)).fit(texts[fit], y[fit])
        flagged[out] = model.predict(texts[out]) == 1
    return evaluate.point_metrics(y, flagged)


def _arrays(frame):
    return frame["text"].to_numpy(dtype=object), (frame["label"] == "spam").to_numpy().astype(int)


def main() -> None:
    metrics = json.loads((ARTIFACTS_DIR / MODEL_VERSION / "metrics.json").read_text(encoding="utf-8"))
    search = metrics["cross_validation"]["logreg"]
    params = search["grid"][search["best"]]["params"]

    unique = load_processed()
    raw = load_raw()
    raw = raw[raw["norm"].isin(unique["norm"])].reset_index(drop=True)
    raw_clusters = raw["norm"].map(unique.set_index("norm")["cluster_id"]).to_numpy()
    train = unique[unique["split"] == "train"]

    jobs = {("split", "random", s): (*_arrays(raw), None, s, params) for s in SEEDS}
    jobs |= {("split", "by_cluster", s): (*_arrays(raw), raw_clusters, s, params) for s in SEEDS}
    for threshold in (0.5, 0.6, 0.7):
        clusters = near_duplicate_clusters(unique["norm"].tolist(), threshold)
        jobs |= {("threshold", str(threshold), s): (*_arrays(unique), clusters, s, params) for s in SEEDS}
    jobs |= {("features", "words", s): (*_arrays(train), train["cluster_id"].to_numpy(), s, params) for s in SEEDS}
    jobs |= {("features", "words_and_characters", s): (*_arrays(train), train["cluster_id"].to_numpy(), s, params, _with_characters) for s in SEEDS}

    results = dict(zip(jobs, Parallel(n_jobs=8)(delayed(_one_run)(*args) for args in jobs.values())))
    report: dict = {"model": "Logistic Regression", "params": params, "seeds": len(SEEDS), "studies": {}}
    for study, variant in dict.fromkeys((a, b) for a, b, _ in jobs):
        runs = [results[study, variant, s] for s in SEEDS]
        report["studies"].setdefault(study, {})[variant] = {
            metric: {"mean": round(float(np.mean([r[metric] for r in runs])), 6), "sd": round(float(np.std([r[metric] for r in runs], ddof=1)), 6)}
            for metric in ("macro_f1", "precision", "recall", "fpr")
        }
    (ARTIFACTS_DIR / "studies").mkdir(parents=True, exist_ok=True)
    (ARTIFACTS_DIR / "studies" / "phase1.json").write_text(json.dumps(report, indent=1) + "\n", encoding="utf-8")

    titles = {"split": "1. Split method (all 5,572 non-empty messages)", "threshold": "2. Clustering threshold (deduplicated messages)", "features": "3. Features (training set only)"}
    for study, variants in report["studies"].items():
        print(titles[study])
        for name, m in variants.items():
            print(f"   {name:<22} Macro-F1 {m['macro_f1']['mean']:.4f} ± {m['macro_f1']['sd']:.4f}   recall {m['recall']['mean']:.3f}   FPR {m['fpr']['mean']:.2%}")


if __name__ == "__main__":
    main()
