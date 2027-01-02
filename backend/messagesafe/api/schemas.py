"""The shape of every request and response. The web app generates its TypeScript types from these."""

from datetime import datetime
from typing import Annotated, Literal

from pydantic import BaseModel, ConfigDict, Field, StringConstraints, model_validator

Role = Literal["viewer", "analyst", "admin"]
Client = Literal["web", "mobile"]
Label = Literal["ham", "spam"]
Language = Literal["en", "vi", "unknown"]
Level = Literal["low", "uncertain", "high", "insufficient"]
ModelKey = Literal["nb", "logreg", "svm"]
Recommendation = Literal["no_action", "review", "verify_source", "caution", "caution_verify"]
Decision = Literal["pending", "safe", "spam", "checking"]
WhyInsufficient = Literal["not_english", "unfamiliar_words", "too_few_words"]

MessageText = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=2000)]
# The apps allow 500 characters. Masking can make a saved note longer, and it must be possible to save it again.
Note = Annotated[str, StringConstraints(strip_whitespace=True, max_length=2000)]


class Output(BaseModel):
    model_config = ConfigDict(from_attributes=True, protected_namespaces=())


class Input(BaseModel):
    model_config = ConfigDict(extra="forbid", protected_namespaces=())


class Page[T](Output):
    items: list[T]
    total: int
    page: int
    page_size: int


class Problem(Output):
    code: str
    detail: str


# --- Access ---


class LoginIn(Input):
    username: str = Field(max_length=40)
    password: str = Field(max_length=200)
    client: Client = "web"


class RefreshIn(Input):
    refresh_token: str = Field(max_length=500)


class UserOut(Output):
    username: str
    name: str
    role: Role


class TokenOut(Output):
    access_token: str
    token_type: Literal["bearer"] = "bearer"
    expires_in: int = Field(description="Seconds until the access token expires")
    refresh_token: str | None = Field(None, description="Only for mobile. The web app gets an HttpOnly cookie instead.")
    user: UserOut


class SessionOut(Output):
    id: str
    client: str
    created_at: datetime
    refreshed_at: datetime
    expires_at: datetime
    current: bool


# --- Analysis ---


class Span(Output):
    """Characters from `start` up to, but not including, `end`."""

    start: int
    end: int


class Bilingual(Output):
    en: str
    vi: str


class BilingualList(Output):
    en: list[str]
    vi: list[str]


class PhraseOut(Output):
    text: str
    weight: float = Field(description="Above 0 pushes towards spam, below 0 towards a normal message")
    spans: list[Span]


class SpamOut(Output):
    level: Level
    score: int | None = Field(description="1-99, or null when there is not enough evidence")
    probability: float | None
    why_insufficient: WhyInsufficient | None
    phrases: list[PhraseOut] = Field(description="The strongest influences, strongest first")
    start: float | None = Field(description="Where the score starts before any phrase counts (log-odds)")
    rest: float | None = Field(description="Sum of the weaker phrases that are not listed")
    scores: dict[ModelKey, int] = Field(description="The score from each model, empty without enough evidence")


class SignOut(Output):
    id: str
    weight: int
    title: Bilingual
    reason: Bilingual
    spans: list[Span]


class WarningsOut(Output):
    active: bool
    points: int
    warning_from: int
    signs: list[SignOut]


class AdviceOut(Output):
    id: Recommendation
    title: Bilingual
    advice: BilingualList


class VersionsOut(Output):
    model: ModelKey
    model_version: str
    dataset_version: str
    ruleset_version: str


class AnalysisOut(Output):
    """Spans are positions in `text`, counted in UTF-16 units like JavaScript and Dart strings."""

    text: str | None = Field(description="null after the text was cleared")
    language: Language
    spam: SpamOut
    warnings: WarningsOut
    recommendation: AdviceOut
    low: float
    high: float
    versions: VersionsOut


class AnalyzeIn(Input):
    """Give either `text` or `sample_id`."""

    text: MessageText | None = None
    sample_id: str | None = Field(None, max_length=10)
    model: ModelKey | None = None

    @model_validator(mode="after")
    def one_source(self):
        if (self.text is None) == (self.sample_id is None):
            raise ValueError("Give either text or sample_id.")
        return self


class SampleOut(Output):
    id: str
    title: str
    text: str
    source: Literal["uci_test", "made_up"]
    scenario: str | None
    msg_id: str | None
    label: Label | None
    translation: str | None
    language: Language
    level: Level
    score: int | None
    scores: dict[ModelKey, int] = Field(description="The score from each model, empty without enough evidence")
    warned: bool
    recommendation: Recommendation


# --- Saved cases ---


class CaseIn(Input):
    """Save a message. Give exactly one source: `text`, `sample_id`, or `run_id` with `position`."""

    text: MessageText | None = None
    sample_id: str | None = Field(None, max_length=10)
    run_id: int | None = None
    position: int | None = None
    model: ModelKey | None = None
    decision: Decision = "pending"
    note: Note | None = None

    @model_validator(mode="after")
    def one_source(self):
        if sum(x is not None for x in (self.text, self.sample_id, self.run_id)) != 1 or (self.run_id is None) != (self.position is None):
            raise ValueError("Give exactly one source: text, sample_id, or run_id with position.")
        return self


class CasePatch(Input):
    decision: Decision | None = None
    note: Note | None = None


class CaseOut(Output):
    id: int
    code: str
    created_at: datetime
    updated_at: datetime
    text: str | None
    language: Language
    level: Level
    score: int | None
    warned: bool
    points: int
    recommendation: Recommendation
    decision: Decision
    note: str | None
    sample_id: str | None
    run_id: int | None
    run_code: str | None
    made_up: bool = Field(description="True for invented demo messages")


class CaseDetail(CaseOut):
    analysis: AnalysisOut


class CaseSummary(Output):
    total: int
    spam_signals: int
    needs_review: int
    scam_warnings: int
    pending: int


class Deleted(Output):
    cases: int
    runs: int = 0


# --- Simulation ---

Cost = Annotated[float, Field(ge=0.1, le=1000)]


class CostsIn(Input):
    missed_spam: Cost = 10
    false_alarm: Cost = 10
    manual_review: Cost = 1


class RunSettings(Input):
    seed: int = Field(42, ge=0, le=999_999)
    size: int = Field(160, ge=10, le=1000)
    spam_rate: float = Field(0.12, ge=0, le=1)
    model: ModelKey = "logreg"
    low: float = Field(0.1, ge=0, le=1)
    high: float = Field(0.9, ge=0, le=1)
    costs: CostsIn = CostsIn()

    @model_validator(mode="after")
    def thresholds_in_order(self):
        if self.low > self.high:
            raise ValueError("The low threshold must not be above the high threshold.")
        return self


class RunIn(RunSettings):
    parent_id: int | None = Field(None, description="The run this is a what-if of")
    note: Note | None = None


class NoteIn(Input):
    note: Note


class RunSummary(Output):
    messages: int
    spam: int
    ham: int
    levels: dict[Level, int]
    spam_signals: int
    needs_review: int
    scam_warnings: int
    spam_caught: int
    missed_spam: int
    false_alarms: int
    false_alarm_rate: float
    cost: float
    cost_per_message: float


class RunOut(Output):
    id: int
    code: str
    created_at: datetime
    owner: str | None = Field(description="null for the demo run that comes with the system")
    mine: bool
    parent_code: str | None
    settings: RunSettings
    versions: VersionsOut
    summary: RunSummary
    fingerprint: str
    same_result_as: str | None = Field(None, description="An earlier run with exactly the same result for every message")
    duration_ms: float
    note: str | None


class RunItemOut(Output):
    position: int
    at_seconds: int
    msg_id: str
    text: str
    label: Label = Field(description="The UCI label: spam or ham, never fraud")
    language: Language
    level: Level
    score: int | None
    warned: bool
    points: int
    signs: list[str]
    recommendation: Recommendation


class RunItemDetail(RunItemOut):
    analysis: AnalysisOut


class Outcome(Output):
    level: Level
    score: int | None
    recommendation: Recommendation


class Difference(Output):
    position: int
    msg_id: str
    label: Label
    text: str
    a: Outcome
    b: Outcome


class Comparison(Output):
    a: RunOut
    b: RunOut
    cost_a: float = Field(description="Cost per message of run a, at the cost settings of run b, so that both can be compared")
    cost_b: float
    differences: list[Difference]


class SweepIn(Input):
    """The same settings over many seeds. Add `b` to compare two settings on the same messages and at the costs of `a`."""

    a: RunSettings
    b: RunSettings | None = None
    seeds: int = Field(30, ge=5, le=100)


class Spread(Output):
    mean: float
    sd: float
    min: float
    max: float
    values: list[float]


class SweepOut(Output):
    seeds: int
    a: dict[str, Spread]
    b: dict[str, Spread] | None


class ThresholdsIn(Input):
    model: ModelKey = "logreg"
    costs: CostsIn = CostsIn()


class PoolCost(Output):
    low: float
    high: float
    missed_spam: int
    false_alarms: int
    needs_review: int
    cost_per_message: float


class CostPoint(Output):
    threshold: float
    low: float = Field(description="Cost per message when this is the low threshold")
    high: float = Field(description="Cost per message when this is the high threshold")


class ThresholdsOut(Output):
    suggested: PoolCost = Field(description="From a formula that is best on average, as long as the scores are accurate")
    cheapest: PoolCost = Field(description="Cheapest on exactly these messages, so partly luck")
    default: PoolCost
    no_range: PoolCost = Field(description="One threshold at 0.5, so no score is uncertain")
    without_score: int = Field(description="Messages without enough evidence. They need a review at any threshold")
    curve: list[CostPoint] = Field(description="One threshold moves while the other one stays at the suggested value")
    messages: int


# --- Model lab ---


class Confusion(Output):
    tn: int
    fp: int
    fn: int
    tp: int


class Range(Output):
    low: float
    high: float


class Intervals(Output):
    macro_f1: Range
    precision: Range
    recall: Range
    fpr: Range


class BandCount(Output):
    ham: int
    spam: int


class CalibrationBin(Output):
    predicted: float
    observed: float
    count: int


class CurvePoint(Output):
    threshold: float
    macro_f1: float
    precision: float
    recall: float
    fpr: float


class ModelResult(Output):
    key: ModelKey
    label: str
    macro_f1: float
    precision: float
    recall: float
    fpr: float
    accuracy: float
    ci95: Intervals
    difference_ci95: Range = Field(description="Macro-F1 minus the default model, 95% interval")
    confusion: Confusion
    bands: dict[Level, BandCount] = Field(description="The levels that the app shows, with the messages that get no score")
    brier: float
    ece: float
    calibration: list[CalibrationBin]
    threshold_curve: list[CurvePoint]
    cv_macro_f1: float
    cv_macro_f1_sd: float
    ms_per_message: float | None


class SplitResult(Output):
    messages: int
    spam: int
    always_ham_accuracy: float
    always_ham_macro_f1: float
    models: list[ModelResult]


class SplitStudy(Output):
    """The same model measured with a random split and with a split by similar content."""

    random_macro_f1: float
    random_fpr: float
    cluster_macro_f1: float
    cluster_fpr: float


class RuleFalseAlarms(Output):
    ham: int
    warned: int


class DatasetOut(Output):
    version: str
    raw: int
    unique: int
    spam: int
    train: int
    validation: int
    test: int
    license: str
    source: str
    citation: str


class ModelLab(Output):
    model_version: str
    default_model: ModelKey
    low: float
    high: float
    seed: int
    dataset: DatasetOut
    validation: SplitResult
    test: SplitResult
    split_study: SplitStudy
    rule_false_alarms: RuleFalseAlarms


# --- Rules and audit ---


class RuleOut(Output):
    id: str
    title: Bilingual
    reason: Bilingual
    enabled: bool
    weight: int
    default_weight: int
    phrases: dict[Literal["en", "vi"], list[str]]


class RulesOut(Output):
    version: str
    warning_from: int
    rules: list[RuleOut]


class RuleSetting(Input):
    enabled: bool = True
    weight: int = Field(ge=1, le=3)


class RulesIn(Input):
    based_on: str = Field(max_length=20, description="The version you edited. Refused if someone changed the rules since.")
    rules: dict[str, RuleSetting]
    note: Annotated[str, StringConstraints(strip_whitespace=True, min_length=3, max_length=200)]


class RevisionOut(Output):
    version: str
    created_at: datetime
    author: str | None
    note: str | None
    settings: dict[str, dict[str, bool | int]]


class AuditOut(Output):
    id: int
    at: datetime
    username: str | None
    action: str
    target: str | None
    detail: dict[str, str | int | float | bool | None]
