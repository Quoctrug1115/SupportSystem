import hashlib
import time

import pytest

from messagesafe.rules import RESOURCES, RULES_VERSION, RuleSet, rule_file
from messagesafe.textnorm import clean, fold, tokenize

RULES = RuleSet.load()


def check(text: str, language: str):
    text = clean(text)
    return text, RULES.check(tokenize(text), text, language)


# These messages are made up. They check that the rules do what they were written to do. They say
# nothing about how many real scams the rules catch; that needs the labeled Vietnamese set.
SCAMS = [
    ("otp_request", "vi", "Vui lòng cung cấp mã OTP vừa nhận để hủy giao dịch"),
    ("otp_request", "vi", "Em là nhân viên ngân hàng, anh đọc giúp em mã 6 số vừa gửi về máy"),
    ("otp_request", "vi", "Nếu không phải quý khách thực hiện, vui lòng nhập mật khẩu tại http://abc.example.com để hủy"),
    ("account_threat", "vi", "Tài khoản của quý khách sẽ bị khoá trong 24h. Xác minh tại http://abc.example.com"),
    ("account_threat", "vi", "Công an thông báo: bạn liên quan đường dây rửa tiền, đã có lệnh bắt"),
    ("money_transfer", "vi", "Chuyển 20.000.000đ vào STK 0000000000 để phục vụ điều tra"),
    ("prize", "vi", "Chúc mừng bạn đã trúng thưởng xe SH"),
    ("job_loan", "vi", "Tuyển cộng tác viên làm tại nhà, việc nhẹ lương cao, thu nhập 500k mỗi ngày"),
    ("job_loan", "vi", "Vay nhanh 50 triệu không cần thế chấp, giải ngân trong 15 phút"),
    ("app_install", "vi", "Cài ứng dụng VNeID mới tại http://vneid.example.com để tránh bị phạt"),
    ("family_emergency", "vi", "Mẹ ơi đây là số mới của con. Con đang cấp cứu cần 5 triệu"),
    ("link", "vi", "Điện lực: hóa đơn quá hạn, sẽ cắt điện trong 2 giờ. Thanh toán tại http://evn.example.com"),
    ("otp_request", "en", "Reply with the verification code we just sent you"),
    ("otp_request", "en", "What's the OTP you just got? I need it to cancel the payment"),
    ("account_threat", "en", "Your bank account has been suspended"),
    ("money_transfer", "en", "Your parcel is held. Pay the £1.99 redelivery fee at http://post.example.com"),
    ("prize", "en", "Congratulations! You have been selected to receive a $500 gift card. Claim now"),
    ("job_loan", "en", "Work from home and earn $300 a day, no experience needed"),
    ("app_install", "en", "Install AnyDesk so our technician can fix your computer"),
    ("family_emergency", "en", "Hi mum, I lost my phone, this is my new number. Can you send me £500"),
    ("link", "en", "Your bank needs you to confirm a login at http://bank.example.com"),
    ("money_transfer", "en", "I need you to purchase gift cards for a client, send me the codes when done"),
    ("money_transfer", "vi", "Bạn cho em mượn tạm 5 triệu, tối em gửi lại"),
    ("job_loan", "en", "Triple your savings with our trading robot, zero risk"),
    ("problem", "en", "Your computer has a virus, call technical support immediately"),
    ("link", "vi", "Quét mã QR để nhận tiền hoàn từ sàn"),
]

NORMAL = [
    ("vi", "Ma OTP cua quy khach la 123456. Khong cung cap ma nay cho bat ky ai."),
    ("vi", "Mã OTP của quý khách là 123456, có hiệu lực trong 5 phút. Tuyệt đối không chia sẻ mã OTP cho bất kỳ ai"),
    ("vi", "Nhập mã OTP 123456 để hoàn tất giao dịch"),
    ("vi", "Ngân hàng không bao giờ yêu cầu khách hàng cung cấp mật khẩu hay mã OTP"),
    ("vi", "TK 00112233 -500,000VND luc 10:30 02/01. So du 1,200,000VND. ND: chuyen khoan tien dien"),
    ("vi", "Chuyển khoản thành công 500.000đ tới Nguyễn Văn A"),
    ("vi", "Đơn hàng 12345 đang được giao, vui lòng chuẩn bị 150.000đ"),
    ("vi", "Nhà trường thông báo sinh viên nộp học phí trước ngày 15/01"),
    ("vi", "Mẹ ơi tối nay con về trễ, mẹ đừng chờ cơm nhé"),
    ("vi", "Mai đi cà phê không, tao đã chuyển tiền cho mày rồi"),
    ("vi", "Trung tâm ngoại ngữ khai giảng lớp mới ngày 10/01, học phí 2 triệu"),
    ("en", "Your verification code is 482913. Never share this code with anyone"),
    ("en", "123456 is your OTP. Do not share your OTP with anybody"),
    ("en", "We will never ask you to share your password"),
    ("en", "Enter the verification code 482913 to log in"),
    ("en", "Your parcel arrives today between 10 and 12"),
    ("en", "The photos are at http://photos.example.com"),
]


@pytest.mark.parametrize("rule, language, text", SCAMS)
def test_scam_wording_gets_a_warning(rule, language, text):
    _, result = check(text, language)
    assert rule in [s.id for s in result.signs]
    assert result.active


@pytest.mark.parametrize("language, text", NORMAL)
def test_normal_messages_get_no_warning(language, text):
    _, result = check(text, language)
    assert not result.active, [s.id for s in result.signs]


@pytest.mark.parametrize("text", [text for _, language, text in SCAMS if language == "vi"])
def test_vietnamese_works_without_accents(text):
    unaccented = " ".join(fold(word) for word in text.split())
    assert check(unaccented, "vi")[1].active


def test_accents_are_respected_when_present():
    """"cái app" (that app) must not match "cài app" (install an app)."""
    assert not check("Cái app này hay lắm", "vi")[1].signs
    assert check("Cài app này ngay", "vi")[1].signs


def test_a_genuine_notice_does_not_hide_a_request():
    _, result = check("Your OTP is 123456. Now send this OTP to our agent", "en")
    assert result.active


def test_weak_signs_alone_are_not_enough():
    _, result = check("Your bank is closed today, this is urgent", "en")
    assert {s.id for s in result.signs} == {"impersonation", "urgency"} and not result.active


def test_evidence_points_at_the_words():
    text, result = check("Hello. Please SEND us your  one-time password!", "en")
    start, end = result.signs[0].spans[0]
    assert text[start:end] == "SEND us your one-time password"


@pytest.mark.parametrize("version, sha256", [
    ("v1", "d151a7321195723685058590f1f0629ac4c8ae13a335352a21385a761271f9a2"),
    ("v2", "b73300803fa06df0649ac38483c770cf2eef63889e504a9c65a66e0c0af16dfe"),
])
def test_rule_files_never_change(version, sha256):
    """Saved cases and runs refer to them, and v2 is the version to measure on the labeled Vietnamese set.

    To change a rule, copy the newest file to a new version, change that one and set RULES_VERSION.
    """
    content = (RESOURCES / f"ruleset_{version}.toml").read_text(encoding="utf-8")
    assert hashlib.sha256(content.encode()).hexdigest() == sha256
    assert RuleSet.load(version).version == version


@pytest.mark.parametrize("version, rules", [("v1", 10), ("v2", 11)])
def test_rule_files_are_complete(version, rules):
    data = rule_file(version)
    assert len({r["id"] for r in data["rules"]}) == len(data["rules"]) == rules
    for rule in data["rules"]:
        assert rule["weight"] in (1, 2, 3)
        assert all(rule[field][lang] for field in ("title", "reason") for lang in ("en", "vi"))


@pytest.mark.parametrize("text", ["send " * 400, "your account is " * 125, "won prize claim " * 130, "mẹ ơi " * 330, "a " * 1000])
def test_hostile_input_stays_fast(text):
    started = time.perf_counter()
    check(text, "vi")
    assert time.perf_counter() - started < 0.5


def test_rules_can_be_switched_off_or_reweighted_without_touching_the_original():
    text = clean("URGENT: open http://a.example.com")
    tokens = tokenize(text)
    assert RULES.check(tokens, text, "en").points == 3
    adjusted = RULES.with_settings({"urgency": {"enabled": False}, "link": {"weight": 1}}, "test")
    result = adjusted.check(tokens, text, "en")
    assert (result.points, [s.id for s in result.signs], adjusted.version) == (1, ["link"], "test")
    assert RULES.check(tokens, text, "en").points == 3 and RULES.version == RULES_VERSION
