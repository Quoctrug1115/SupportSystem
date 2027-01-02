"""The prepared messages offered in the app. They live in data/samples/samples.toml."""

import tomllib
from dataclasses import dataclass

from .paths import ROOT


@dataclass(frozen=True)
class Sample:
    id: str
    title: str
    text: str
    source: str  # "uci_test" or "made_up"
    scenario: str | None = None  # "A", "B1", "B2" or "B3" for the demo script
    msg_id: str | None = None
    label: str | None = None  # the UCI label; made-up messages have none
    translation: str | None = None

    @property
    def origin(self) -> str:
        if self.source == "made_up":
            return "DEMO: made up, not used for any metric"
        return f"UCI test set, labelled {self.label}"


def load_samples() -> list[Sample]:
    data = tomllib.loads((ROOT / "data" / "samples" / "samples.toml").read_text(encoding="utf-8"))
    return [Sample(**s) for s in data["samples"]]
