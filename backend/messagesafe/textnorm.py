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
    (?P<placeholder><(?:\#|DECIMAL|TIME|URL|EMAIL)>|\[(?:PHONE|LINK|EMAIL|CODE|NUMBER)\])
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
                # Written by redact(). A masked message must get the same score as the original.
                "[phone]": "xxphone", "[link]": "xxurl", "[email]": "xxemail", "[code]": "xxcode", "[number]": "xxnum"}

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


def redact(text: str) -> str:
    """Mask identifying details before saving. Names are not detected and need a manual check."""
    cleaned, out, pos = clean(text), [], 0
    for t in tokenize(cleaned):
        mask = {"email": "[EMAIL]", "url": "[LINK]", "phone": "[PHONE]", "code": "[CODE]"}.get(t.kind)
        if t.kind == "number" and sum(c.isdigit() for c in cleaned[t.start : t.end]) >= 4:
            mask = "[NUMBER]"
        if mask:
            out += [cleaned[pos : t.start], mask]
            pos = t.end
    return "".join(out) + cleaned[pos:]
