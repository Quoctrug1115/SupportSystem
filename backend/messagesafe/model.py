"""The spam scoring model used at run time.

All three compared models (Naive Bayes, Logistic Regression, Linear SVM) are linear:

    log-odds(spam) = bias + sum of the contribution of each phrase

So after training with scikit-learn, one table of weights is all we need to keep. The API does not
need scikit-learn, and the explanation is the calculation itself, not a separate estimate.
"""

import json
import math
from dataclasses import dataclass
from pathlib import Path

from .textnorm import clean, phrase_spans, tokenize


@dataclass(frozen=True)
class Contribution:
    phrase: str
    weight: float  # added to the log-odds: positive leans towards spam, negative towards ham
    spans: list[tuple[int, int]]  # positions in the clean() text


@dataclass(frozen=True)
class Score:
    probability: float
    known_words: int  # distinct words in the message that the model saw in training
    bias: float
    contributions: list[Contribution]  # strongest influence first


@dataclass(frozen=True)
class LinearTextModel:
    key: str
    label: str
    version: str
    dataset_version: str
    bias: float
    features: dict[str, tuple[float, float]]  # phrase -> (idf, calibrated weight)

    def score(self, text: str) -> Score:
        tokens = tokenize(clean(text))
        found = {p: where for p, where in phrase_spans(tokens).items() if p in self.features}
        tfidf = {p: (1 + math.log(len(where))) * self.features[p][0] for p, where in found.items()}
        length = math.sqrt(sum(v * v for v in tfidf.values())) or 1.0
        contributions = [Contribution(p, tfidf[p] / length * self.features[p][1], where) for p, where in found.items()]
        contributions.sort(key=lambda c: (-abs(c.weight), c.phrase))
        log_odds = self.bias + math.fsum(c.weight for c in contributions)
        known = {t.norm for t in tokens if t.kind == "word" and t.norm in self.features}
        return Score(_sigmoid(log_odds), len(known), self.bias, contributions)

    def save(self, path: Path) -> None:
        path.write_text(json.dumps(self.__dict__, ensure_ascii=False, sort_keys=True, separators=(",", ":")) + "\n", encoding="utf-8")

    @classmethod
    def load(cls, path: Path) -> "LinearTextModel":
        data = json.loads(path.read_text(encoding="utf-8"))
        data["features"] = {p: tuple(v) for p, v in data["features"].items()}
        return cls(**data)


def _sigmoid(z: float) -> float:
    return 1 / (1 + math.exp(-z)) if z >= 0 else math.exp(z) / (1 + math.exp(z))
