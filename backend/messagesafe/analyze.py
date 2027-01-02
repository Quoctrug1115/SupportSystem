"""Analyze one message: spam score, scam warning signs, recommendation.

Run: python -m messagesafe.analyze "text of the message"
     python -m messagesafe.analyze            (shows the demo scenarios)
"""

import copy
import json
import sys
import tomllib
from dataclasses import dataclass
from functools import lru_cache

from . import language
from .decision import RECOMMENDATIONS, shown_score, spam_level
from .model import LinearTextModel
from .paths import ARTIFACTS_DIR
from .rules import RESOURCES, RuleSet, Warnings
from .textnorm import clean, show, tokenize

# Fewer known words than this is not enough evidence. On the validation set all 26 such messages
# were ham, and they included the only ham message that scored above 90.
MIN_KNOWN_WORDS = 3


@dataclass(frozen=True)
class Phrase:
    text: str
    weight: float  # positive pushes towards spam, negative towards ham
    spans: list[tuple[int, int]]


@dataclass(frozen=True)
class SpamResult:
    level: str  # "low", "uncertain", "high" or "insufficient"
    score: int | None  # 1-99, None when there is not enough evidence
    probability: float | None
    why_insufficient: str | None  # a key of WHY
    phrases: list[Phrase]  # strongest influence first


@dataclass(frozen=True)
class Analysis:
    text: str  # the cleaned text that all spans refer to
    language: str
    spam: SpamResult
    warnings: Warnings
    recommendation: str
    model: str
    model_version: str
    ruleset_version: str


class Analyzer:
    def __init__(self, models: dict[str, LinearTextModel], default: str, rules: RuleSet, low: float, high: float):
        self.models, self.default, self.rules, self.low, self.high = models, default, rules, low, high

    @classmethod
    def load(cls, version: str = "v1") -> "Analyzer":
        folder = ARTIFACTS_DIR / version
        metrics = json.loads((folder / "metrics.json").read_text(encoding="utf-8"))
        models = {key: LinearTextModel.load(folder / f"{key}.json") for key in metrics["labels"]}
        return cls(models, metrics["default_model"], RuleSet.load(), metrics["thresholds"]["low"], metrics["thresholds"]["high"])

    def adjusted(self, *, rules: RuleSet | None = None, low: float | None = None, high: float | None = None) -> "Analyzer":
        """A copy with other rules or thresholds. The models are shared, so this is cheap."""
        other = copy.copy(self)
        other.rules = rules or self.rules
        other.low = self.low if low is None else low
        other.high = self.high if high is None else high
        return other

    def analyze(self, text: str, model: str | None = None) -> Analysis:
        chosen = self.models[model or self.default]
        cleaned = clean(text)
        tokens = tokenize(cleaned)
        words = {t.norm for t in tokens if t.kind == "word"}
        score = chosen.score(cleaned)
        detected = language.detect(words, score.known_words / max(len(words), 1))

        if detected != "en" or score.known_words < MIN_KNOWN_WORDS:
            reason = {"vi": "not_english", "unknown": "unfamiliar_words", "en": "too_few_words"}[detected]
            spam = SpamResult("insufficient", None, None, reason, [])
        else:
            phrases = [Phrase(show(c.phrase), c.weight, c.spans) for c in score.contributions]
            level = spam_level(score.probability, self.low, self.high)
            spam = SpamResult(level, shown_score(score.probability), score.probability, None, phrases)

        warnings = self.rules.check(tokens, cleaned, detected)
        return Analysis(cleaned, detected, spam, warnings, RECOMMENDATIONS[spam.level, warnings.active],
                        chosen.key, chosen.version, self.rules.version)


@lru_cache
def recommendation_texts() -> dict:
    """Title and advice for every recommendation, in English and Vietnamese."""
    return tomllib.loads((RESOURCES / "recommendations.toml").read_text(encoding="utf-8"))


LEVELS = {"low": "Low", "uncertain": "Uncertain", "high": "High", "insufficient": "Not enough evidence"}
WHY = {
    "not_english": "the spam model only knows English",
    "unfamiliar_words": "most of the words are unknown to the spam model",
    "too_few_words": "too few words that the spam model knows",
}


def describe(analyzer: Analyzer, text: str) -> str:
    a = analyzer.analyze(text)
    lines = [f'  Message        "{a.text}"']
    if a.spam.score is None:
        lines.append(f"  Spam score     -          {LEVELS[a.spam.level]} ({WHY[a.spam.why_insufficient]})")
    else:
        others = ", ".join(f"{m.label} {analyzer.analyze(text, key).spam.score}" for key, m in analyzer.models.items())
        lines.append(f"  Spam score     {a.spam.score:>3}/100    {LEVELS[a.spam.level]}   ({others})")
        for sign, word in ((1, "towards spam"), (-1, "towards ham")):
            top = [f"{p.text} {p.weight:+.1f}" for p in a.spam.phrases if p.weight * sign > 0][:5]
            lines.append(f"    {word:<13}{', '.join(top) or '-'}")
    lines.append(f"  Scam signs     {a.warnings.points} points  {'WARNING' if a.warnings.active else 'no warning'}")
    for s in a.warnings.signs:
        lines.append(f"    +{s.weight} {s.title['en']}: " + ", ".join(f'"{a.text[x:y]}"' for x, y in s.spans))
    advice = recommendation_texts()[a.recommendation]
    lines += [f"  Recommended    {advice['title']['en']}"] + [f"    - {line}" for line in advice["advice"]["en"]]
    return "\n".join(lines)


def main() -> None:
    analyzer = Analyzer.load()
    if len(sys.argv) > 1:
        print(describe(analyzer, " ".join(sys.argv[1:])))
        return
    from .samples import load_samples

    for sample in load_samples():
        if sample.scenario:
            print(f"\n[{sample.scenario}] {sample.title}  ({sample.origin})")
            print(describe(analyzer, sample.text))
    print("\nThe spam score and the scam signs are separate results. Neither one says that a message is fraud.")


if __name__ == "__main__":
    main()
