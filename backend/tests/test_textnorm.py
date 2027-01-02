import time

import pytest

from messagesafe.textnorm import clean, normalize, phrase_spans, phrases, redact, tokenize


@pytest.mark.parametrize("text, expected", [
    ("Call 09061749602 now", "call xxphone now"),
    ("You won £1,000 cash", "you won xxmoney cash"),
    ("only 150p/msg or 10ppm", "only xxmoney or xxmoney"),
    ("txt WIN to 87121", "txt win to xxcode"),
    ("go to www.prize.co.uk/win?x=1 today", "go to xxurl today"),
    ("mail a.b@abc.vn", "mail xxemail"),
    ("see u at 5.30", "see u at xxnum"),
    ("entry 08452810075over18", "entry xxphone over xxnum"),
    ("Chuyển 1.500.000đ vào 0912 345 678", "chuyển xxmoney vào xxphone"),  # Vietnamese input
    ("phí 500k hoặc 2 triệu", "phí xxmoney hoặc xxmoney"),
])
def test_entities_become_shared_tokens(text, expected):
    assert normalize(text) == expected


def test_anonymized_numbers_look_like_real_numbers():
    """UCI has "<#>" only in ham messages, so the model must not see a difference."""
    assert normalize("I have &lt;#&gt; books") == normalize("I have 12 books")


def test_clean_repairs_encoding_and_hidden_characters():
    assert clean("I\x92m  here\u200b &amp; ok\n") == "I'm here & ok"
    assert clean("cafe\u0301") == "caf\u00e9"  # combining accents become single letters


def test_token_positions_point_at_the_original_words():
    text = clean("URGENT! Send £500 via http://a.example/x today, call 09061749602")
    for token in tokenize(text):
        if token.kind == "word":
            assert text[token.start : token.end].lower() == token.norm
    spans = phrase_spans(tokenize(text))
    start, end = spans["call xxphone"][0]
    assert text[start:end] == "call 09061749602"


def test_phrases_count_repeats():
    assert sorted(phrases("free free call")) == ["call", "free", "free", "free call", "free free"]


def test_redact_hides_identifiers_but_keeps_meaning():
    hidden = redact("Pay £1,500 to account 19031234567890, OTP 482913, call 0906 174 9602, see http://abc.co.uk/x, mail a@b.com")
    for secret in ("19031234567890", "482913", "0906", "abc.co.uk", "a@b.com"):
        assert secret not in hidden
    assert "£1,500" in hidden and "OTP" in hidden


@pytest.mark.parametrize("text", ["a1" * 1000, "a." * 1000, "a@" * 1000, "1 " * 1000, "1-" * 1000, "-" * 2000, "www." * 500, "a-" * 1000])
def test_hostile_input_stays_fast(text):
    started = time.perf_counter()
    redact(text)
    assert time.perf_counter() - started < 0.5
