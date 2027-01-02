"""Write database/messagesafe.sql: all tables, with everything that comes with the project.

The file is made from a new database. So it never contains the accounts' passwords, sessions, saved cases or the
audit log of this computer. How to load it: database/README.md

Run: make dump
"""

import os
import subprocess

os.environ["POSTGRES_DB"] = "messagesafe_dump"  # exists only while this runs

from sqlalchemy import update
from sqlalchemy.orm import Session

from ..paths import ROOT
from .db import get_engine
from .fresh_db import create_fresh_db, drop_db
from .settings import get_settings
from .tables import User

FILE = ROOT / "database" / "messagesafe.sql"


def main() -> None:
    settings = get_settings()
    create_fresh_db()
    try:
        with Session(get_engine()) as db:
            # When the API starts on this database, it sets the password from .env.
            db.execute(update(User).values(password_hash="not set"))
            db.commit()
        # Plain INSERT lines work in every tool, and no owner means that the name of the user does not matter.
        command = ["docker", "compose", "exec", "-T", "db", "pg_dump", "--no-owner", "--no-privileges", "--column-inserts", "--rows-per-insert=100",
                   "-U", settings.postgres_user, settings.postgres_db]
        dump = subprocess.run(command, cwd=ROOT, check=True, stdout=subprocess.PIPE, encoding="utf-8").stdout
    finally:
        drop_db()
    # These two lines are only understood by the newest versions of psql.
    lines = [line for line in dump.splitlines() if not line.startswith(("\\restrict ", "\\unrestrict "))]
    FILE.parent.mkdir(exist_ok=True)
    FILE.write_text("-- MessageSafe. How to load this file: README.md in the same folder.\n" + "\n".join(lines) + "\n", encoding="utf-8")
    print(f"Written: {FILE.relative_to(ROOT)}, {FILE.stat().st_size / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
