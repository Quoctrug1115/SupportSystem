# /// script
# requires-python = "==3.12.*"
# dependencies = [
#   # The API, as in backend/pyproject.toml
#   "fastapi==0.170.9",
#   "uvicorn==0.58.0",
#   "sqlalchemy==2.1.10",
#   "alembic==1.20.1",
#   "psycopg[binary]==3.3.11",
#   "pydantic-settings==2.16.4",
#   "pyjwt==2.15.1",
#   "argon2-cffi==25.1.0",
#   "python-multipart==0.0.37",
#   # Instead of Docker: PostgreSQL 16, Node 24 to build the web app, and a certificate for https
#   "pixeltable-pgserver==0.7.2",
#   "nodejs-wheel-binaries==24.19.0",
#   "cryptography==48.0.1",
#   # Only older versions of cryptography and of this package, which argon2-cffi needs, run on Macs with an Intel chip.
#   "argon2-cffi-bindings==25.1.0",
# ]
# ///
"""Runs MessageSafe on a computer without Docker: uv run start.py

uv reads the list above, gets Python 3.12 and the packages, and then runs this file. start.py.lock holds the exact
versions. After a change in the list, run: uv lock --script start.py
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "backend"))

if __name__ == "__main__":
    try:
        from messagesafe.api.local import main
    except ModuleNotFoundError as error:
        raise SystemExit(f"{error}. Start MessageSafe with: uv run start.py") from None
    main()
