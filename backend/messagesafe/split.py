"""Group near-duplicate messages into clusters and split the data by cluster.

Spam is often one template sent many times with a few words changed. With a random split, a close
copy of a test message is already in the training set, and the results look better than they are.
"""

import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.model_selection import StratifiedGroupKFold

SEED = 42
# Chosen by reading message pairs: at 0.7 some messages from the same template are still separated,
# at 0.5 unrelated messages start to merge. Thresholds are compared in artifacts/studies/phase1.json.
SIMILARITY_THRESHOLD = 0.6


def near_duplicate_clusters(texts: list[str], threshold: float = SIMILARITY_THRESHOLD) -> np.ndarray:
    """Link messages whose similarity (cosine over 3-5 character n-grams) reaches the threshold.

    Messages connected directly or through other messages end up in the same cluster.
    """
    x = TfidfVectorizer(analyzer="char_wb", ngram_range=(3, 5), sublinear_tf=True, dtype=np.float32).fit_transform(texts)
    rows, cols = [], []
    for start in range(0, x.shape[0], 500):  # in blocks, to keep memory use low
        similarity = (x[start : start + 500] @ x.T).toarray()
        r, c = np.nonzero(similarity >= threshold)
        rows.append(r + start)
        cols.append(c)
    r, c = np.concatenate(rows), np.concatenate(cols)
    graph = coo_matrix((np.ones(len(r), dtype=np.int8), (r, c)), shape=(len(texts), len(texts)))
    return connected_components(graph, directed=False)[1]


def grouped_split(is_spam: np.ndarray, clusters: np.ndarray, seed: int = SEED) -> np.ndarray:
    """Make 5 parts with similar spam rates: 1 for test, 1 for validation, 3 for training."""
    folds = StratifiedGroupKFold(n_splits=5, shuffle=True, random_state=seed)
    names = np.full(len(is_spam), "train", dtype=object)
    for name, (_, members) in zip(("test", "validation"), folds.split(clusters, is_spam, clusters)):
        names[members] = name
    return names
