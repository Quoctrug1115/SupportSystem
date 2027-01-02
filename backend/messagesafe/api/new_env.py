"""Create .env with random secrets. An existing file is never touched.

Run: python -m messagesafe.api.new_env
"""

import os
import secrets

from ..paths import ROOT


def main() -> None:
    path = ROOT / ".env"
    demo_password = f"demo-{secrets.randbelow(10**6):06d}"
    try:
        descriptor = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)  # readable only by you
    except FileExistsError:
        print(".env already exists, nothing changed")
        return
    with os.fdopen(descriptor, "w", encoding="utf-8", newline="\n") as file:
        file.write("# Random passwords for this computer only. Never commit this file.\n")
        file.write(f"POSTGRES_PASSWORD={secrets.token_hex(16)}\nJWT_SECRET={secrets.token_hex(32)}\n")
        file.write(f"# Password of the three demo accounts: viewer, analyst, admin\nDEMO_PASSWORD={demo_password}\n")
    print(f"Created .env. Demo accounts: viewer, analyst, admin. Password: {demo_password}")


if __name__ == "__main__":
    main()
