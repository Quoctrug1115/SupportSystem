"""Tell Vietnamese, English and everything else apart.

The spam model was trained on English only, so this decides whether its score may be shown at all.
"""

import re

from .textnorm import fold

# Below this share of words known to the model, a text is not treated as English. Chosen on the
# validation set, where the messages under it are written in other languages or run together.
MIN_KNOWN_SHARE = 0.4

_VIETNAMESE_LETTER = re.compile(r"[ăđơư\u1EA0-\u1EF9]", re.IGNORECASE)
# Common Vietnamese words without accents. None of them occurs in the UCI train or validation set.
_UNACCENTED = frozenset(
    "khong duoc cua nguoi tien quy khach khoan ngan chuyen nhan trong truoc thuong hoac neu cac mot nhu toi gui giup "
    "dien thoai vui cung ngay phut viec luong trung hoan thanh toan dich thong khoa voi nhe nay xac nhap coc vay biet hong".split()
)


def detect(words: set[str], known_share: float) -> str:
    """Return "vi", "en" or "unknown" for the distinct words of a message."""
    vietnamese = sum(1 for w in words if _VIETNAMESE_LETTER.search(w) or fold(w) in _UNACCENTED)
    if vietnamese >= 2 or (vietnamese == 1 and known_share < MIN_KNOWN_SHARE):
        return "vi"
    return "en" if known_share >= MIN_KNOWN_SHARE else "unknown"
