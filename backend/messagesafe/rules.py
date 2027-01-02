"""Scam warning signs: a readable list of phrases matched against the words of a message.

The rules know nothing about the spam score and never change it. The phrase syntax is explained at
the top of each rule file in resources/. Older files stay, because saved cases and runs refer to them.
"""

import copy
import re
import tomllib
from bisect import bisect_left, bisect_right
from dataclasses import dataclass, replace
from functools import lru_cache
from pathlib import Path

from .textnorm import DISPLAY, Token, fold

RESOURCES = Path(__file__).parent / "resources"
RULES_VERSION = "v2"

_GAP = r"(?:[^ |]+ ){0,5}"
_SENTENCE_END = re.compile(r"[.!?;|]")
# Vietnamese has two spellings for the same tone: "khoá" and "khóa". Use the second one everywhere.
_TONE_STYLE = {"oà": "òa", "oá": "óa", "oả": "ỏa", "oã": "õa", "oạ": "ọa", "oè": "òe", "oé": "óe", "oẻ": "ỏe",
               "oẽ": "õe", "oẹ": "ọe", "uỳ": "ùy", "uý": "úy", "uỷ": "ủy", "uỹ": "ũy", "uỵ": "ụy"}


@dataclass(frozen=True)
class Sign:
    id: str
    weight: int
    title: dict[str, str]  # {"en": ..., "vi": ...}
    reason: dict[str, str]
    spans: list[tuple[int, int]]  # the matching words in the clean() text


@dataclass(frozen=True)
class Warnings:
    points: int
    active: bool  # True when the signs add up to a warning
    signs: list[Sign]  # strongest first


@dataclass(frozen=True)
class Rule:
    id: str
    weight: int
    title: dict[str, str]
    reason: dict[str, str]
    phrases: dict[str, list[list[re.Pattern]]]
    unless: dict[str, list[list[re.Pattern]]]


def _tone(word: str) -> str:
    for old, new in _TONE_STYLE.items():
        word = word.replace(old, new)
    return word


def _word(word: str) -> str:
    """Match a word as written or without accents. "cái" does not match "cài", but "cai" matches both."""
    if word.startswith("["):
        return re.escape(word)
    stem, ending = (word[:-1], "[^ |]*") if word.endswith("*") else (word, "")
    return f"(?:{'|'.join(dict.fromkeys((re.escape(_tone(stem)), re.escape(fold(stem)))))}){ending}"


def _compile(phrase: str, lists: dict[str, list[str]]) -> list[re.Pattern]:
    """Turn a phrase into one pattern for each side of "+"."""
    patterns = []
    for side in phrase.split(" + "):
        regex = r"(?<![^ ])"
        for item in side.split():
            if item == "...":
                regex += _GAP
            elif item.startswith("{"):
                options = sorted(lists[item[1:-1]], key=len, reverse=True)
                regex += "(?:" + "|".join(" ".join(map(_word, option.split())) for option in options) + ") "
            else:
                regex += _word(item) + " "
        patterns.append(re.compile(regex))
    return patterns


@lru_cache
def rule_file(version: str = RULES_VERSION) -> dict:
    """The rules as written. A change by an admin, such as "v2-r3", belongs to the file "v2"."""
    return tomllib.loads((RESOURCES / f"ruleset_{version.split('-')[0]}.toml").read_text(encoding="utf-8"))


class RuleSet:
    def __init__(self, data: dict):
        self.version: str = data["version"]
        self.warning_from: int = data["warning_from"]
        lists = data["lists"]
        self.rules = [
            Rule(
                id=r["id"], weight=r["weight"], title=r["title"], reason=r["reason"],
                phrases={lang: [_compile(p, lists[lang]) for p in r.get(lang, [])] for lang in lists},
                unless={lang: [_compile(p, lists[lang]) for p in r.get(f"unless_{lang}", [])] for lang in lists},
            )
            for r in data["rules"]
        ]

    @classmethod
    def load(cls, version: str = RULES_VERSION) -> "RuleSet":
        return cls(rule_file(version))

    def with_settings(self, settings: dict[str, dict], version: str) -> "RuleSet":
        """A copy where some rules are switched off or have another weight.

        Example: {"urgency": {"enabled": False}, "link": {"weight": 1}}
        """
        other = copy.copy(self)
        other.version = version
        other.rules = [replace(r, weight=settings.get(r.id, {}).get("weight", r.weight))
                       for r in self.rules if settings.get(r.id, {}).get("enabled", True)]
        return other

    def check(self, tokens: list[Token], cleaned: str, language: str) -> Warnings:
        # Vietnamese scams often mix in English words, so English phrases are always checked.
        # Vietnamese phrases are skipped for English text, where "gap" does not mean "gấp".
        languages = ("en",) if language == "en" else ("en", "vi")
        text, starts = _rule_text(tokens, cleaned)
        signs = []
        for rule in self.rules:
            spans = [span for lang in languages for span in _matches(text, rule.phrases[lang], rule.unless[lang])]
            if spans:
                where = [(tokens[bisect_right(starts, a) - 1].start, tokens[bisect_left(starts, b) - 1].end) for a, b in spans]
                signs.append(Sign(rule.id, rule.weight, rule.title, rule.reason, _merge(where)))
        signs.sort(key=lambda s: -s.weight)
        points = sum(s.weight for s in signs)
        return Warnings(points, points >= self.warning_from, signs)


def _rule_text(tokens: list[Token], cleaned: str) -> tuple[str, list[int]]:
    """The words separated by single spaces, with "|" between sentences, and where each word starts."""
    text, starts = "", []
    for i, token in enumerate(tokens):
        if i and _SENTENCE_END.search(cleaned[tokens[i - 1].end : token.start]):
            text += "| "
        starts.append(len(text))
        text += DISPLAY.get(token.norm, _tone(token.norm)) + " "
    return text, starts


def _matches(text: str, phrases: list[list[re.Pattern]], unless: list[list[re.Pattern]]) -> list[tuple[int, int]]:
    blocked = [m.span() for sides in unless for side in sides for m in side.finditer(text)]
    found = []
    for sides in phrases:
        hits = [[m.span() for m in side.finditer(text) if not any(m.start() < b and a < m.end() for a, b in blocked)] for side in sides]
        if all(hits):
            found += [span for side in hits for span in side]
    return found


def _merge(spans: list[tuple[int, int]]) -> list[tuple[int, int]]:
    merged: list[tuple[int, int]] = []
    for start, end in sorted(spans):
        if merged and start <= merged[-1][1]:
            merged[-1] = (merged[-1][0], max(end, merged[-1][1]))
        else:
            merged.append((start, end))
    return merged
