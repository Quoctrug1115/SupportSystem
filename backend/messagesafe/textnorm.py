"""Text normalization and tokenization.

Training, scoring, warning rules and highlighting in the UI all share this tokenizer. Every token
remembers its position in the text, so an explanation points at the exact phrase the user sees.
"""

import html
import re
import unicodedata
from functools import lru_cache
from typing import NamedTuple

# Some UCI messages were decoded incorrectly from cp1252, e.g. "I\x92m" instead of "I'm".
_CP1252_FIX = {0x91: "'", 0x92: "'", 0x93: '"', 0x94: '"', 0x96: "-", 0x97: "-", 0x85: "..."}
_INVISIBLE = re.compile(r"[\x00-\x08\x0b-\x1f\x7f-\x9f\u00ad\u200b-\u200f\u202a-\u202e\u2060-\u2064\ufeff]")

_TLD = "com|net|org|info|biz|mobi|tv|uk|vn|xyz|top|club|online|site|shop|vip|cc|ly|gl|io|app|link"

# Branch order is priority order: "£1000" must match as money before it can match as a number.
_TOKEN = re.compile(
    rf"""
    (?P<placeholder><(?:\#|DECIMAL|TIME|URL|EMAIL)>|\[(?:PHONE|LINK|EMAIL|CODE|NUMBER|PASSWORD)\])
  | (?P<email>(?<![\w.+-])[\w.+-]+@[\w-]+(?:\.[\w-]+)+)
  | (?P<url>(?<![\w.-])(?:https?://[^\s<>"]+|www\.[^\s<>"]+|(?:[a-z0-9-]+\.)+(?:{_TLD})\b(?:/[^\s<>"]*)?))
  | (?P<money>[£$€₫]\s?\d+(?:[.,]\d+)*
        |(?<![\w.,])\d+(?:[.,]\d+)*(?:(?:k|đ|p(?:pm|/?min|/?msg|/?te?xt)?)\b
            |\s?(?:pounds?|quid|usd|gbp|eur|vnd|vnđ|đồng|dong|triệu|trieu|tỷ|nghìn|ngàn)\b))
  | (?P<phone>(?<!\w)\+?\(?\d(?:[\s().-]?\d){{7,14}}(?!\d))
  | (?P<code>(?<!\w)\d{{5,6}}(?!\d))
  | (?P<number>\d+(?:[.,:/]\d+)*)
  | (?P<word>[^\W\d_]+(?:'[^\W\d_]+)*)
    """,
    re.VERBOSE | re.IGNORECASE,
)

_ENTITY = {"email": "xxemail", "url": "xxurl", "money": "xxmoney", "phone": "xxphone", "code": "xxcode", "number": "xxnum"}

# The dataset authors replaced real numbers with "<#>", but only in ham messages. Left as is, the
# model would learn that artifact instead of the content, so it maps to the same token as a number.
_PLACEHOLDER = {"<#>": "xxnum", "<decimal>": "xxnum", "<time>": "xxnum", "<url>": "xxurl", "<email>": "xxemail",
                # Written by redact() and mask(). A redacted message must get the same score as the original.
                "[phone]": "xxphone", "[link]": "xxurl", "[email]": "xxemail", "[code]": "xxcode", "[number]": "xxnum", "[password]": "xxcode"}

# How entity tokens are shown to users.
DISPLAY = {"xxemail": "[email]", "xxurl": "[link]", "xxmoney": "[money]", "xxphone": "[phone]", "xxcode": "[code]", "xxnum": "[number]"}


class Token(NamedTuple):
    norm: str  # normalized form used by the model
    start: int  # position in the clean() text
    end: int
    kind: str


def clean(text: str) -> str:
    """Fix encoding errors, drop hidden characters, collapse whitespace. This is the text users see."""
    text = html.unescape(text).translate(_CP1252_FIX)
    text = unicodedata.normalize("NFC", text).replace("’", "'").replace("‘", "'")
    return re.sub(r"\s+", " ", _INVISIBLE.sub("", text)).strip()


def tokenize(cleaned: str) -> list[Token]:
    """Split clean() text into tokens, replacing URLs, phone numbers, money etc. with shared tokens."""
    tokens = []
    for m in _TOKEN.finditer(cleaned):
        kind = m.lastgroup
        if kind == "word":
            norm = m.group().lower()
        elif kind == "placeholder":
            norm = _PLACEHOLDER[m.group().lower()]
        else:
            norm = _ENTITY[kind]
        tokens.append(Token(norm, m.start(), m.end(), kind))
    return tokens


@lru_cache(maxsize=4096)
def fold(word: str) -> str:
    """Lowercase without accents: "Mã" becomes "ma"."""
    return "".join("d" if c == "đ" else unicodedata.normalize("NFD", c)[0] for c in word.lower())


def show(phrase: str) -> str:
    """A model phrase as users should see it: "call xxphone" becomes "call [phone]"."""
    return " ".join(DISPLAY.get(word, word) for word in phrase.split())


def normalize(text: str) -> str:
    """The normalized token string. Used to find duplicate and near-duplicate messages."""
    return " ".join(t.norm for t in tokenize(clean(text)))


def phrase_spans(tokens: list[Token]) -> dict[str, list[tuple[int, int]]]:
    """Every word and every pair of adjacent words, with their positions. These are the model features."""
    spans: dict[str, list[tuple[int, int]]] = {}
    for i, token in enumerate(tokens):
        spans.setdefault(token.norm, []).append((token.start, token.end))
        if i + 1 < len(tokens):
            after = tokens[i + 1]
            spans.setdefault(f"{token.norm} {after.norm}", []).append((token.start, after.end))
    return spans


def phrases(text: str) -> list[str]:
    """The feature list passed to TfidfVectorizer during training."""
    return [p for p, where in phrase_spans(tokenize(clean(text))).items() for _ in where]


# --- Masking ---

_IDENTIFIERS = {"email": "[EMAIL]", "url": "[LINK]", "phone": "[PHONE]", "code": "[CODE]"}

# A password is neither a number nor a link. Only the words in front of it or its look give it away.
# These patterns read the text in lower case and without accents, so "mật khẩu" is "mat khau".
_BETWEEN = r"(?:\s*(?:[:=]|(?:is|la|cua|ban|em|anh|chi|minh|toi|your|my|the|new|moi|nay|wifi|so|xac|nhan|thuc|bao|mat|otp|pin|number)(?!\w)))*\s*"
_INSTRUCTION = r"(?:please|never|do|don|click|tap|enter|must|use|khong|vui|hay|xin|nhap|bam|phai)(?!\w)"
# After a password word: a word with a digit or a symbol, or any word that directly follows ":" or "=".
_PASSWORD = re.compile(rf"(?<!\w)(?:password|passcode|pwd|mat khau|(?:pass|mk)(?=\s*(?:[:=]|(?:wifi|is|la)(?!\w)))){_BETWEEN}"
                       rf"(?P<secret>(?=\S{{4}})\S*[\d@#$&*]\S*|(?:(?<=[:=])|(?<=[:=] ))(?!{_INSTRUCTION})\S+)")
# After a code word: 839-201, 839 201 or AB-4471.
_CODE = re.compile(rf"(?<!\w)(?:otp|pin|cvv|cvc|code|ma){_BETWEEN}(?P<secret>\d{{2,4}}(?:[ -]\d{{2,4}})+|[a-z]*-?\d[\w-]*)(?![\w%])")
# Anywhere: a mix such as X7K9P2 or Trung@2005.
_MIX = re.compile(r"(?<!\w)(?P<secret>[a-z0-9@#$]{6,})(?!\w)")
_SWITCH = re.compile(r"(?<=\d)(?=[a-z])|(?<=[a-z])(?=\d)")


class Masked(NamedTuple):
    """A text that is ready to be stored."""

    text: str
    hidden: list[tuple[int, int, str]]  # start and end of each detail in the clean() text, and its mask

    def moved(self, start: int, end: int) -> tuple[int, int]:
        """Where a part of the clean() text is now. A part that touches a hidden detail covers its whole mask."""
        new_start, new_end = start, end
        for a, b, mask in self.hidden:
            longer = len(mask) - (b - a)
            if b <= start:
                new_start += longer
            elif a < start:
                new_start -= start - a
            if b <= end:
                new_end += longer
            elif a < end:
                new_end += b - end + longer
        return new_start, new_end


def _identifiers(cleaned: str) -> list[tuple[int, int, str]]:
    found = []
    for t in tokenize(cleaned):
        if t.kind in _IDENTIFIERS:
            found.append((t.start, t.end, _IDENTIFIERS[t.kind]))
        elif t.kind == "number" and sum(c.isdigit() for c in cleaned[t.start : t.end]) >= 4:
            found.append((t.start, t.end, "[NUMBER]"))
    return found


def _secrets(cleaned: str) -> list[tuple[int, int, str]]:
    plain = "".join(fold(c)[:1] or c for c in cleaned)  # one character for each character, so positions stay the same
    other = [t for t in tokenize(cleaned) if t.kind in ("money", "email", "url")]
    found = []
    for mask, pattern in (("[PASSWORD]", _PASSWORD), ("[CODE]", _CODE), ("[CODE]", _MIX)):
        for m in pattern.finditer(plain):
            secret = m["secret"].rstrip(".,;!?)")
            start, end, digits = m.start("secret"), m.start("secret") + len(secret), sum(c.isdigit() for c in secret)
            if pattern is _CODE and digits < 3:  # "the code is valid for 5 minutes"
                continue
            if pattern is _MIX and not (0 < digits < len(secret) and ({*secret} & {*"@#$"} or len(_SWITCH.findall(secret)) >= 3)):
                continue
            if secret and not any(start < t.end and t.start < end for t in other):
                found.append((start, end, mask))
    return found


def _hide(cleaned: str, found: list[tuple[int, int, str]]) -> Masked:
    hidden, out, pos = [], [], 0
    for start, end, mask in sorted(found, key=lambda x: (x[0], -x[1])):
        if hidden and start < hidden[-1][1]:  # two details overlap: one mask for both
            start, mask = hidden[-1][0], hidden[-1][2]
            end = max(end, hidden.pop()[1])
        hidden.append((start, end, mask))
    for start, end, mask in hidden:
        out += [cleaned[pos:start], mask]
        pos = end
    return Masked("".join(out) + cleaned[pos:], hidden)


def redact(text: str) -> str:
    """Mask the public UCI messages. Each mask stands for the token that was there, so the result stays exactly the same."""
    cleaned = clean(text)
    return _hide(cleaned, _identifiers(cleaned)).text


def mask(text: str) -> Masked:
    """Mask what a user wrote before it is stored. Unlike redact() it also hides codes such as 839-201 and most passwords.

    Names and home addresses are not recognized, so the apps tell users to remove them.
    """
    cleaned = clean(text)
    return _hide(cleaned, _secrets(cleaned) + _identifiers(cleaned))
