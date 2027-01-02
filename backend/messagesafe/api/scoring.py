"""The analyzer as the API uses it, kept in memory for each rule revision."""

import json
import math
from functools import lru_cache

from sqlalchemy import select
from sqlalchemy.orm import Session

from ..analyze import Analysis, Analyzer, recommendation_texts
from ..rules import RuleSet, rule_file
from ..simulation import Judged, judge
from ..textnorm import Masked, normalize
from . import schemas as s
from .tables import Case, Message, RulesetRevision

MODEL_VERSION = "v1"
SHOWN_PHRASES = 12


@lru_cache
def base_analyzer() -> Analyzer:
    return Analyzer.load(MODEL_VERSION)


@lru_cache(maxsize=8)
def _analyzer(version: str, settings: str) -> Analyzer:
    return base_analyzer().adjusted(rules=RuleSet.load(version).with_settings(json.loads(settings), version))


@lru_cache(maxsize=8)
def _pool(version: str, settings: str, messages: tuple[tuple[str, str, str], ...]) -> list[Judged]:
    analyzer = _analyzer(version, settings)
    return [judge(analyzer, *message) for message in messages]


def current_revision(db: Session) -> RulesetRevision:
    return db.scalars(select(RulesetRevision).order_by(RulesetRevision.id.desc()).limit(1)).one()


def revision(db: Session, version: str) -> RulesetRevision:
    return db.scalars(select(RulesetRevision).where(RulesetRevision.version == version)).one()


def analyzer_for(rules: RulesetRevision) -> Analyzer:
    return _analyzer(rules.version, json.dumps(rules.settings, sort_keys=True))


def pool_for(db: Session, rules: RulesetRevision) -> list[Judged]:
    """Every simulation message with its model and rule results. Takes a third of a second the first time."""
    messages = db.execute(select(Message.id, Message.label, Message.text).order_by(Message.id)).all()
    return _pool(rules.version, json.dumps(rules.settings, sort_keys=True), tuple(map(tuple, messages)))


# --- Turning results into responses ---


def spans_for_apps(text: str, spans: list) -> list[s.Span]:
    """Python counts an emoji as 1 character, JavaScript and Dart count it as 2. Convert to their way."""
    offsets = [0]
    for c in text:
        offsets.append(offsets[-1] + (2 if c > "\uffff" else 1))
    return [s.Span(start=offsets[a], end=offsets[b]) for a, b in spans]


def advice(recommendation: str) -> s.AdviceOut:
    return s.AdviceOut(id=recommendation, **recommendation_texts()[recommendation])


def scores(analyzer: Analyzer, analysis: Analysis) -> dict[str, int]:
    """The score of every model for the same message."""
    if analysis.spam.score is None:
        return {}
    return {key: analyzer.analyze(analysis.text, key).spam.score for key in analyzer.models}


def _spam(analyzer: Analyzer, model: str, text: str, level: str, score: int | None, probability: float | None, why: str | None,
          phrases: list[dict], all_scores: dict[str, int]) -> s.SpamOut:
    start = rest = None
    if phrases:  # start + listed phrases + rest = the log-odds of the score
        start = analyzer.models[model].bias
        rest = math.log(probability / (1 - probability)) - start - sum(p["weight"] for p in phrases)
    listed = [s.PhraseOut(text=p["text"], weight=p["weight"], spans=spans_for_apps(text, p["spans"])) for p in phrases]
    return s.SpamOut(level=level, score=score, probability=probability, why_insufficient=why, phrases=listed, start=start, rest=rest, scores=all_scores)


def _warnings(ruleset_version: str, text: str, points: int, active: bool, signs: list[dict]) -> s.WarningsOut:
    file = rule_file(ruleset_version)
    rules = {rule["id"]: rule for rule in file["rules"]}
    shown = [s.SignOut(id=x["id"], weight=x["weight"], title=rules[x["id"]]["title"], reason=rules[x["id"]]["reason"],
                       spans=spans_for_apps(text, x["spans"])) for x in signs]
    return s.WarningsOut(active=active, points=points, warning_from=file["warning_from"], signs=shown)


def _versions(analyzer: Analyzer, model: str, model_version: str, ruleset_version: str) -> s.VersionsOut:
    return s.VersionsOut(model=model, model_version=model_version, dataset_version=analyzer.models[model].dataset_version, ruleset_version=ruleset_version)


def listed_phrases(analysis: Analysis) -> list[dict]:
    return [{"text": p.text, "weight": p.weight, "spans": p.spans} for p in analysis.spam.phrases[:SHOWN_PHRASES]]


def listed_signs(analysis: Analysis) -> list[dict]:
    return [{"id": x.id, "weight": x.weight, "spans": x.spans} for x in analysis.warnings.signs]


def stored_phrases(analysis: Analysis, masked: Masked) -> list[dict]:
    """The phrases that the masked text still shows. A hidden password must not be stored as a phrase."""
    shown = []
    for phrase in listed_phrases(analysis):
        moved = [(span, masked.moved(*span)) for span in phrase["spans"]]
        spans = [new for old, new in moved if normalize(masked.text[slice(*new)]) == normalize(analysis.text[slice(*old)])]
        if spans:
            shown.append({**phrase, "spans": spans})
    return shown


def stored_signs(analysis: Analysis, masked: Masked) -> list[dict]:
    return [{**sign, "spans": [masked.moved(*span) for span in sign["spans"]]} for sign in listed_signs(analysis)]


def analysis_out(analyzer: Analyzer, analysis: Analysis) -> s.AnalysisOut:
    spam, warnings = analysis.spam, analysis.warnings
    return s.AnalysisOut(
        text=analysis.text, language=analysis.language,
        spam=_spam(analyzer, analysis.model, analysis.text, spam.level, spam.score, spam.probability, spam.why_insufficient,
                   listed_phrases(analysis), scores(analyzer, analysis)),
        warnings=_warnings(analysis.ruleset_version, analysis.text, warnings.points, warnings.active, listed_signs(analysis)),
        recommendation=advice(analysis.recommendation), low=analyzer.low, high=analyzer.high,
        versions=_versions(analyzer, analysis.model, analysis.model_version, analysis.ruleset_version),
    )


def case_analysis(case: Case) -> s.AnalysisOut:
    """The analysis as it was when the case was saved, even if the rules changed since."""
    analyzer, text = base_analyzer(), case.text or ""
    return s.AnalysisOut(
        text=case.text, language=case.language,
        spam=_spam(analyzer, case.model, text, case.level, case.score, case.probability, case.why_insufficient, case.phrases, case.scores),
        warnings=_warnings(case.ruleset_version, text, case.points, case.warned, case.signs),
        recommendation=advice(case.recommendation), low=case.low, high=case.high,
        versions=_versions(analyzer, case.model, case.model_version, case.ruleset_version),
    )
