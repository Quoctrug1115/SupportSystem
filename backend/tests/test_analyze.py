import json

import pytest

from messagesafe import language
from messagesafe.analyze import WHY, Analyzer, recommendation_texts
from messagesafe.decision import RECOMMENDATIONS
from messagesafe.paths import ARTIFACTS_DIR
from messagesafe.rules import RuleSet
from messagesafe.rules_report import measure
from messagesafe.samples import load_samples
from messagesafe.textnorm import fold, redact

from . import rule_messages


@pytest.fixture(scope="module")
def analyzer():
    if not (ARTIFACTS_DIR / "v1" / "metrics.json").exists():
        pytest.skip("No trained model yet. Run `make train` first.")
    return Analyzer.load()


def test_language_of_typical_messages(analyzer):
    assert analyzer.analyze("Are you coming to the office today?").language == "en"
    assert analyzer.analyze("Tối nay mình đi ăn phở nhé").language == "vi"
    assert analyzer.analyze("Tai khoan cua quy khach se bi khoa").language == "vi"
    assert analyzer.analyze("Dai <#> naal eruku.").language == "unknown"


def test_no_uci_message_is_taken_for_vietnamese(messages):
    from messagesafe.textnorm import tokenize

    for text in messages["text"]:
        assert language.detect({t.norm for t in tokenize(text) if t.kind == "word"}, 1.0) != "vi"


@pytest.mark.parametrize("text, reason", [
    ("Yes fine", "too_few_words"),
    ("http://a.example.com/x", "unfamiliar_words"),
    ("Dai <#> naal eruku.", "unfamiliar_words"),
    ("Ngân hàng ABC: tài khoản của quý khách sẽ bị khóa", "not_english"),
    ("", "unfamiliar_words"),
])
def test_no_score_without_enough_evidence(analyzer, text, reason):
    spam = analyzer.analyze(text).spam
    assert (spam.level, spam.score, spam.probability, spam.phrases) == ("insufficient", None, None, [])
    assert spam.why_insufficient == reason and reason in WHY


def test_score_never_claims_certainty(analyzer, messages):
    scores = [analyzer.analyze(text).spam.score for text in messages["text"].iloc[::5]]
    assert {min(s for s in scores if s), max(s for s in scores if s)} == {1, 99}


def test_every_combination_has_a_recommendation_with_text():
    levels = ("low", "uncertain", "high", "insufficient")
    assert set(RECOMMENDATIONS) == {(level, warned) for level in levels for warned in (False, True)}
    for key in RECOMMENDATIONS.values():
        text = recommendation_texts()[key]
        assert text["title"]["en"] and text["title"]["vi"] and len(text["advice"]["en"]) == len(text["advice"]["vi"]) > 0


def test_a_scam_warning_always_says_not_to_share_codes():
    for (_, warned), key in RECOMMENDATIONS.items():
        if warned:
            assert any("OTP" in line for line in recommendation_texts()[key]["advice"]["en"])


def test_the_two_results_do_not_influence_each_other(analyzer, messages):
    """Removing every rule leaves the spam result unchanged, and changing the model leaves the signs unchanged."""
    empty = RuleSet({"version": "none", "warning_from": 3, "lists": {"en": {}, "vi": {}}, "rules": []})
    without_rules = Analyzer(analyzer.models, analyzer.default, empty, analyzer.low, analyzer.high)
    for text in [s.text for s in load_samples()] + messages["text"].iloc[:200].tolist():
        full = analyzer.analyze(text)
        assert without_rules.analyze(text).spam == full.spam
        assert all(analyzer.analyze(text, key).warnings == full.warnings for key in analyzer.models)


def test_masking_personal_details_does_not_change_the_result(analyzer, messages):
    for text in messages["text"].iloc[::7]:
        original, masked = analyzer.analyze(text), analyzer.analyze(redact(text))
        assert masked.spam.probability == original.spam.probability
        assert [s.id for s in masked.warnings.signs] == [s.id for s in original.warnings.signs]


def test_rules_do_what_they_were_written_for(analyzer):
    """Also without accents, which is how many people write Vietnamese on a phone."""
    plain = lambda message: " ".join(fold(word) for word in message.split())
    for change in (str, plain):
        warned = lambda message: analyzer.analyze(change(message)).warnings.active
        assert [m for m in rule_messages.SCAMS if not warned(m)] == []
        assert [m for m in rule_messages.NORMAL if warned(m)] == []


def test_rules_report_is_up_to_date(analyzer, messages):
    """The Model lab shows these numbers. After a change, run: make rules"""
    report = json.loads((ARTIFACTS_DIR / "v1" / "rules_report.json").read_text(encoding="utf-8"))
    assert report["ruleset"] == analyzer.rules.version
    assert report["test"] == json.loads(json.dumps(measure(analyzer, messages[messages["split"] == "test"])))


def test_uci_samples_come_from_the_test_split_and_are_masked(messages):
    by_id = messages.set_index("msg_id")
    for sample in load_samples():
        if sample.source == "uci_test":
            row = by_id.loc[sample.msg_id]
            assert (row["split"], row["label"]) == ("test", sample.label)
            assert sample.text == redact(row["text"])


def test_made_up_samples_are_marked_as_demo():
    made_up = [s for s in load_samples() if s.source == "made_up"]
    assert made_up and all(s.label is None and s.msg_id is None and s.origin.startswith("DEMO") for s in made_up)


def test_demo_scenarios(analyzer):
    results = {s.scenario: analyzer.analyze(s.text) for s in load_samples() if s.scenario}
    assert {k: (a.spam.level, a.warnings.active, a.recommendation) for k, a in results.items()} == {
        "A": ("low", False, "no_action"),
        "B1": ("high", True, "caution_verify"),
        "B2": ("insufficient", False, "review"),
        "B3": ("insufficient", True, "verify_source"),
    }
