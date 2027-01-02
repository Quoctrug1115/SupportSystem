"""What training measured: model comparison, confusion matrices, thresholds, calibration."""

from fastapi import APIRouter

from .. import schemas as s
from .. import scoring
from ..db import Db
from ..security import Viewer
from ..tables import DatasetVersion, ModelVersion

router = APIRouter(prefix="/models", tags=["models"])
MODEL_ORDER = ("nb", "logreg", "svm")


def _range(pair: list[float]) -> dict[str, float]:
    return {"low": pair[0], "high": pair[1]}


def _split(metrics: dict, timing: dict, rules: dict, name: str) -> s.SplitResult:
    part, baseline = metrics[name], metrics[name]["always_ham_baseline"]
    models = []
    for key in MODEL_ORDER:  # PostgreSQL does not keep the order of JSON keys
        m, search = part["models"][key], metrics["cross_validation"][key]
        best = search["grid"][search["best"]]
        models.append(s.ModelResult(
            key=key, label=metrics["labels"][key], **{k: m[k] for k in ("macro_f1", "precision", "recall", "fpr", "accuracy", "confusion", "threshold_curve")}, bands=rules[name]["bands"][key],
            ci95={metric: _range(pair) for metric, pair in m["ci95"].items()}, difference_ci95=_range(m["macro_f1_minus_default_ci95"]), brier=m["calibration"]["brier"], ece=m["calibration"]["ece"], calibration=m["calibration"]["bins"],
            cv_macro_f1=best["macro_f1"], cv_macro_f1_sd=best["macro_f1_sd"], ms_per_message=timing["models"][key]["score_ms_p50"],
        ))
    return s.SplitResult(messages=part["messages"], spam=part["spam"], always_ham_accuracy=baseline["accuracy"], always_ham_macro_f1=baseline["macro_f1"], models=models)


@router.get("/current")
def current(caller: Viewer, db: Db) -> s.ModelLab:
    """Results on real English messages from UCI. Made-up samples are never part of these numbers."""
    version = db.get(ModelVersion, scoring.MODEL_VERSION)
    manifest = db.get(DatasetVersion, version.dataset_version).manifest
    metrics, timing, rules = version.report["metrics"], version.report["timing"], version.report["rules"]
    study, alarms = version.report["studies"]["studies"]["split"], rules["test"]["ham"]
    return s.ModelLab(
        model_version=version.version, default_model=version.default_model, low=version.low, high=version.high, seed=metrics["seed"],
        dataset=s.DatasetOut(
            version=version.dataset_version, raw=manifest["quality"]["rows"], unique=manifest["quality"]["unique_rows"], spam=manifest["quality"]["unique_spam"],
            **{name: manifest["split"][name]["messages"] for name in ("train", "validation", "test")},
            license=manifest["source"]["license"], source=manifest["source"]["page"], citation=manifest["source"]["citation"],
        ),
        validation=_split(metrics, timing, rules, "validation"), test=_split(metrics, timing, rules, "test"),
        split_study=s.SplitStudy(
            random_macro_f1=study["random"]["macro_f1"]["mean"], random_fpr=study["random"]["fpr"]["mean"],
            cluster_macro_f1=study["by_cluster"]["macro_f1"]["mean"], cluster_fpr=study["by_cluster"]["fpr"]["mean"],
        ),
        rule_false_alarms=s.RuleFalseAlarms(ham=alarms["messages"], warned=alarms["warned"]),
    )
