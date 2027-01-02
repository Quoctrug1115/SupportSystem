"""Shared paths. Everything the project produces stays inside the project folder."""

import os
from pathlib import Path

ROOT = Path(os.environ.get("MESSAGESAFE_HOME", Path(__file__).resolve().parents[2]))
RAW_DIR = ROOT / "data" / "raw" / "uci_sms"
PROCESSED_DIR = ROOT / "data" / "processed"
ARTIFACTS_DIR = ROOT / "artifacts"
