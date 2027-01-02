import numpy as np
from sklearn.feature_extraction.text import TfidfVectorizer

from messagesafe import dataset
from messagesafe.split import SIMILARITY_THRESHOLD


def test_every_source_row_is_read(messages):
    raw = dataset.load_raw()
    assert len(raw) == 5574
    assert raw["label"].value_counts().to_dict() == {"ham": 4827, "spam": 747}


def test_no_duplicates_or_conflicting_labels_remain(messages):
    assert messages["norm"].is_unique
    assert (messages["norm"] != "").all()


def test_clusters_never_cross_splits(messages):
    assert (messages.groupby("cluster_id")["split"].nunique() == 1).all()


def test_no_lookalike_of_a_held_out_message_is_in_train(messages):
    """Re-check leakage by measuring similarity directly, without relying on the cluster_id column."""
    x = TfidfVectorizer(analyzer="char_wb", ngram_range=(3, 5), sublinear_tf=True).fit_transform(messages["norm"])
    for name in ("validation", "test"):
        inside = (messages["split"] == name).to_numpy()
        closest = (x[inside] @ x[~inside].T).max(axis=1).toarray()
        assert closest.max() < SIMILARITY_THRESHOLD + 1e-6


def test_split_sizes_and_class_balance(messages):
    share = messages["split"].value_counts(normalize=True)
    assert np.allclose([share["train"], share["validation"], share["test"]], [0.6, 0.2, 0.2], atol=0.01)
    spam_rate = (messages["label"] == "spam").groupby(messages["split"]).mean()
    assert spam_rate.max() - spam_rate.min() < 0.01
