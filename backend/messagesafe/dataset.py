"""Download the UCI SMS Spam Collection, check its quality, remove duplicates and split it.

Run: python -m messagesafe.dataset
"""

import csv
import hashlib
import io
import json
import urllib.request
import zipfile

import pandas as pd

from . import split
from .dataset_info import CITATION, DATASET_VERSION, LICENSE, SOURCE_PAGE, SOURCE_SHA256, SOURCE_URL
from .paths import PROCESSED_DIR, RAW_DIR
from .textnorm import clean, normalize, redact, tokenize

EXPECTED = {"ham": 4827, "spam": 747}


def download() -> bytes:
    """Get the original zip file. Later runs read it from disk, so no network is needed."""
    path = RAW_DIR / "sms_spam_collection.zip"
    if not path.exists():
        with urllib.request.urlopen(SOURCE_URL, timeout=60) as response:
            content = response.read()
        RAW_DIR.mkdir(parents=True, exist_ok=True)
        path.write_bytes(content)
    content = path.read_bytes()
    digest = hashlib.sha256(content).hexdigest()
    if digest != SOURCE_SHA256:
        raise ValueError(f"The downloaded file differs from the original (sha256 {digest}). Delete {path} and run again.")
    return content


def load_raw() -> pd.DataFrame:
    """Read all 5,574 messages.

    Quote handling must be off: with default settings read_csv silently loses 2 rows, because some
    messages contain an unmatched " character.
    """
    content = zipfile.ZipFile(io.BytesIO(download())).read("SMSSpamCollection")
    df = pd.read_csv(
        io.BytesIO(content), sep="\t", header=None, names=["label", "raw_text"],
        quoting=csv.QUOTE_NONE, keep_default_na=False, encoding="utf-8",
    )
    if df["label"].value_counts().to_dict() != EXPECTED:
        raise ValueError(f"Row counts do not match the UCI documentation: {df['label'].value_counts().to_dict()}")
    df.insert(0, "msg_id", [f"UCI-{i:04d}" for i in range(1, len(df) + 1)])
    df["text"] = df["raw_text"].map(clean)
    df["norm"] = df["raw_text"].map(normalize)
    return df


def deduplicate(df: pd.DataFrame) -> pd.DataFrame:
    """Keep one copy of each text. Drop messages that are empty or carry two different labels."""
    labels_per_text = df.groupby("norm")["label"].transform("nunique")
    usable = df[(labels_per_text == 1) & (df["norm"] != "")]
    return usable.drop_duplicates("norm").reset_index(drop=True)


def quality_report(raw: pd.DataFrame, unique: pd.DataFrame) -> dict:
    labels_per_text = raw.groupby("norm")["label"].nunique()
    kinds = raw["text"].map(lambda t: {tok.kind for tok in tokenize(t)})
    return {
        "rows": len(raw),
        "ham": int((raw["label"] == "ham").sum()),
        "spam": int((raw["label"] == "spam").sum()),
        "exact_duplicates": int(raw.duplicated("raw_text").sum()),
        "duplicates_after_normalization": int(raw.duplicated("norm").sum()),
        "empty_after_normalization": int((raw["norm"] == "").sum()),
        "texts_with_conflicting_labels": int((labels_per_text > 1).sum()),
        "unique_rows": len(unique),
        "unique_spam": int((unique["label"] == "spam").sum()),
        "median_length": {k: float(v) for k, v in raw.groupby("label")["text"].apply(lambda s: s.str.len().median()).items()},
        "percent_containing": {
            label: {kind: round(100 * float(kinds[raw["label"] == label].map(lambda s, k=kind: k in s).mean()), 1)
                    for kind in ("url", "email", "phone", "code", "money")}
            for label in ("ham", "spam")
        },
        "anonymization_placeholder_rows": {
            label: int(raw.loc[raw["label"] == label, "text"].str.contains(r"<(?:#|DECIMAL|TIME|URL|EMAIL)>").sum())
            for label in ("ham", "spam")
        },
    }


def build() -> dict:
    raw = load_raw()
    messages = deduplicate(raw)
    messages["cluster_id"] = split.near_duplicate_clusters(messages["norm"].tolist())
    messages["split"] = split.grouped_split((messages["label"] == "spam").to_numpy(), messages["cluster_id"].to_numpy())

    cluster_sizes = messages["cluster_id"].map(messages["cluster_id"].value_counts())
    manifest = {
        "dataset_version": DATASET_VERSION,
        "source": {"name": "UCI SMS Spam Collection", "page": SOURCE_PAGE, "file": SOURCE_URL, "sha256": SOURCE_SHA256,
                   "license": LICENSE, "citation": CITATION},
        "label_meaning": "ham = legitimate message, spam = unwanted message. These are NOT fraud labels.",
        "quality": quality_report(raw, messages),
        "near_duplicates": {
            "cosine_threshold": split.SIMILARITY_THRESHOLD,
            "clusters": int(messages["cluster_id"].nunique()),
            "messages_in_shared_clusters": int((cluster_sizes > 1).sum()),
            "spam_in_shared_clusters": int(((cluster_sizes > 1) & (messages["label"] == "spam")).sum()),
            "largest_cluster": int(cluster_sizes.max()),
        },
        "split": {
            "method": "StratifiedGroupKFold by content cluster, 60/20/20",
            "seed": split.SEED,
            **{name: {"messages": len(part), "spam": int((part["label"] == "spam").sum())}
               for name, part in messages.groupby("split")},
        },
    }
    columns = ["msg_id", "label", "text", "norm", "cluster_id", "split"]
    PROCESSED_DIR.mkdir(parents=True, exist_ok=True)
    messages[columns].to_parquet(PROCESSED_DIR / f"{DATASET_VERSION}.parquet", index=False)
    (PROCESSED_DIR / f"{DATASET_VERSION}.manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    write_simulation_pool(messages[messages["split"] == "validation"])
    return manifest


def write_simulation_pool(validation: pd.DataFrame) -> None:
    """Masked validation messages for the API, which runs its simulations without pandas."""
    rows = [json.dumps({"msg_id": r.msg_id, "label": r.label, "text": redact(r.text)}, ensure_ascii=False) for r in validation.itertuples()]
    (PROCESSED_DIR / "simulation_pool.json").write_text("[\n" + ",\n".join(rows) + "\n]\n", encoding="utf-8")


def load_processed() -> pd.DataFrame:
    path = PROCESSED_DIR / f"{DATASET_VERSION}.parquet"
    if not path.exists():
        raise FileNotFoundError("No processed data yet. Run `make data` first.")
    return pd.read_parquet(path)


def main() -> None:
    m = build()
    q, near, parts = m["quality"], m["near_duplicates"], m["split"]
    print(f"Dataset {m['dataset_version']}: {q['rows']} messages ({q['ham']} ham, {q['spam']} spam)")
    print(f"Exact duplicates: {q['exact_duplicates']} | duplicates after normalization: {q['duplicates_after_normalization']} | conflicting labels: {q['texts_with_conflicting_labels']}")
    print(f"Unique messages left: {q['unique_rows']}, including {q['unique_spam']} spam")
    print(f"In near-duplicate clusters: {near['messages_in_shared_clusters']} messages, {near['spam_in_shared_clusters']} of them spam; the largest cluster has {near['largest_cluster']}")
    for name in ("train", "validation", "test"):
        print(f"  {name:<10} {parts[name]['messages']:>5} messages, {parts[name]['spam']:>3} spam")
    print(f"Saved to {PROCESSED_DIR}")


if __name__ == "__main__":
    main()
