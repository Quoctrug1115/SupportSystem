import time

import pytest

from messagesafe.textnorm import clean, mask, normalize, phrase_spans, phrases, redact, tokenize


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


@pytest.mark.parametrize("text, secret, hidden", [
    ("Your code is 839-201", "839-201", "Your code is [CODE]"),
    ("Your OTP is 839 201. Do not share it.", "839 201", "Your OTP is [CODE]. Do not share it."),
    ("Mã OTP của bạn là 839-201", "839-201", "Mã OTP của bạn là [CODE]"),
    ("Ma xac nhan: 839 201", "839 201", "Ma xac nhan: [CODE]"),
    ("PIN 4471, CVV 123", "123", "PIN [CODE], CVV [CODE]"),
    ("Booking reference X7K9P2", "X7K9P2", "Booking reference [CODE]"),
    ("My password is Sunshine99!", "Sunshine99", "My password is [PASSWORD]!"),
    ("The wifi password is blue-house-7", "blue-house", "The wifi password is [PASSWORD]"),
    ("wifi password: letmein and the door is open", "letmein", "wifi password: [PASSWORD] and the door is open"),
    ("Mật khẩu của em là Trung@2005", "2005", "Mật khẩu của em là [PASSWORD]"),
    ("mk: matkhau123", "matkhau123", "mk: [PASSWORD]"),
    ("Pass wifi là abc12345 nha", "abc12345", "Pass wifi là [PASSWORD] nha"),
    ("try Trung@2005", "2005", "try [CODE]"),
])
def test_mask_hides_codes_and_passwords(text, secret, hidden):
    assert mask(text).text == hidden and secret not in hidden


@pytest.mark.parametrize("text", [
    "Your password has been changed", "I typed my password 3 times", "password must have 8 characters", "Mật khẩu phải có 8 ký tự",
    "Password: please enter it on the official site only", "Mật khẩu: không đưa cho ai", "Không chia sẻ mật khẩu cho bất kỳ ai",
    "The code expires in 5 minutes", "20% off with code SAVE20", "Mã giảm giá cho bạn", "I paid $45.20, she paid 2 triệu",
    "mk đi 2 người thôi", "ok, pass me the salt", "room 12B at 7pm, c u 2nite", "Covid19 news and mp3 files",
])
def test_mask_leaves_ordinary_messages_alone(text):
    assert mask(text).text == text


def test_mask_does_not_recognize_names_and_home_addresses():
    """The apps say so, and ask the user to remove them. Change their texts if this ever changes."""
    text = "Lan lives at 12 Green Street"
    assert mask(text).text == text


def test_positions_move_with_the_masked_text():
    text = "Lan, call 0912 345 678 now, the password is hunter2, thanks"
    masked = mask(text)
    place = lambda part: (text.index(part), text.index(part) + len(part))
    shown = lambda part: masked.text[slice(*masked.moved(*place(part)))]
    for part in ("Lan", "call", "now", "the password is", "thanks"):
        assert shown(part) == part
    assert shown("call 0912 345 678") == "call [PHONE]"
    assert shown("hunter2") == shown("unt") == "[PASSWORD]"
    assert shown("678 now, the password is hun") == "[PHONE] now, the password is [PASSWORD]"


@pytest.mark.parametrize("text", ["a1" * 1000, "a." * 1000, "a@" * 1000, "1 " * 1000, "1-" * 1000, "-" * 2000, "www." * 500, "a-" * 1000,
                                  "@" * 2000, "mk:" * 660, "password " + "is " * 660, "ma cua ban la " * 140, "code " + "12-" * 660])
def test_hostile_input_stays_fast(text):
    started = time.perf_counter()
    redact(text)
    mask(text)
    assert time.perf_counter() - started < 0.5
