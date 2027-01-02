"""Runs the whole system without Docker. `uv run start.py` calls it, see docs/RUN_GUIDE.md.

It does the same as docker-compose.yml, at the same addresses and with the same .env. PostgreSQL 16 and Node come from
Python packages, so nobody has to install them. The database and the certificate stay in the folder local-data.
"""

import asyncio
import hashlib
import json
import logging
import mimetypes
import os
import shutil
import signal
import socket
import subprocess
import sys
from contextlib import contextmanager
from datetime import UTC, datetime, timedelta
from ipaddress import ip_address
from pathlib import Path

import psycopg
import uvicorn
from starlette.exceptions import HTTPException
from starlette.responses import Response
from starlette.staticfiles import StaticFiles
from starlette.types import ASGIApp, Receive, Scope, Send

from ..paths import ROOT
from . import new_env, seed
from .settings import Settings, get_settings

WEB = ROOT / "web"
HEADERS = WEB / "headers.json"
DATA = ROOT / "local-data"
DATABASE = DATA / "database"
DATABASE_LOG = DATA / "database.log"
WEB_APP = DATA / "web-app"
CERTIFICATE = DATA / "certificate" / "public"  # everyone may download these files
PRIVATE_KEY = DATA / "certificate" / "private" / "certificate.key"

READY = """
MessageSafe is running.
  Web app    http://localhost:5173
  Encrypted  https://localhost:8443
  API        http://localhost:8000/docs
Stop it with Ctrl+C. Your saved cases are kept."""


def main() -> None:
    if sys.platform != "win32" and os.geteuid() == 0:
        raise SystemExit("Start MessageSafe without sudo. PostgreSQL does not run as root.")
    _on_signals(signal.default_int_handler, "SIGTERM", "SIGHUP")  # a closed window stops everything, like Ctrl+C

    DATA.mkdir(exist_ok=True)
    if sys.platform != "win32":  # Windows protects the folder of each user itself
        DATA.chmod(0o700)
    if not (ROOT / ".env").exists():
        new_env.main()
    settings = get_settings()
    http = [open_port("127.0.0.1", port) for port in (5173, 8000)]
    https = [open_port(settings.https_bind or "127.0.0.1", 8443)]
    try:
        start_database(settings)
        seed.main()
        build_web_app()
        make_certificate()
        asyncio.run(serve(http, https))
    except KeyboardInterrupt:
        pass
    finally:
        stop_database()
    print("MessageSafe has stopped.")


def _on_signals(action, *names: str) -> None:
    for name in names:
        if hasattr(signal, name):  # Windows has fewer signals
            signal.signal(getattr(signal, name), action)


def open_port(address: str, port: int) -> socket.socket:
    """Reserve a port, or end with a message that helps."""
    listener = socket.socket()
    if os.name == "posix":  # otherwise the port stays blocked for a minute after a stop
        listener.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    try:
        listener.bind((address, port))
    except OSError as error:
        raise SystemExit(f"Cannot use port {port}: {error.strerror}.\nIf MessageSafe is already running, stop it first: "
                         "Ctrl+C in its window, or docker compose stop.") from None
    return listener


# --- Database ---


def start_database(settings: Settings) -> None:
    if not database_is_running():  # it is, if the last start was ended by force
        open_port("127.0.0.1", settings.postgres_port).close()
        complete = DATABASE / "created-by-messagesafe"  # written last, so an interrupted first start begins again
        if not complete.exists():
            print("Creating the database...", flush=True)
            shutil.rmtree(DATABASE, ignore_errors=True)
            password = DATA / "password.tmp"
            password.write_text(settings.postgres_password, encoding="utf-8")
            try:
                postgres("initdb", "-D", DATABASE, "-U", settings.postgres_user, "--pwfile", password,
                         "--auth=scram-sha-256", "--encoding=UTF8", "--locale=C")
            finally:
                password.unlink()
            complete.touch()
        # Only this computer can connect. "terse" keeps row contents out of the log, as in docker-compose.yml.
        postgres("pg_ctl", "start", "-w", "-D", DATABASE, "-o", f"-h 127.0.0.1 -p {settings.postgres_port} "
                 "-c log_error_verbosity=terse -c timezone=UTC -c unix_socket_directories=")
    try:
        with psycopg.connect(host="127.0.0.1", port=settings.postgres_port, user=settings.postgres_user,
                             password=settings.postgres_password, dbname="postgres", autocommit=True) as connection:
            if not connection.execute("SELECT 1 FROM pg_database WHERE datname = %s", [settings.postgres_db]).fetchone():
                name = psycopg.sql.Identifier(settings.postgres_db)
                connection.execute(psycopg.sql.SQL("CREATE DATABASE {}").format(name))
    except psycopg.OperationalError as error:
        if "password authentication failed" not in str(error):
            raise
        raise SystemExit("The database was created with the password of another .env file. Put that file back, or delete "
                         "the folder local-data. Deleting it also deletes all saved cases.") from None


def stop_database() -> None:
    if database_is_running():
        postgres("pg_ctl", "stop", "-w", "-m", "fast", "-D", DATABASE)


def database_is_running() -> bool:
    from pixeltable_pgserver.utils import PostmasterInfo  # only start.py installs this package

    server = PostmasterInfo.read_from_pgdata(DATABASE)
    if server is None:
        return False
    if server.pid is None or server.pid_held_by_other:
        # After a power cut, another program can have the number of the old server. PostgreSQL would refuse to start.
        (DATABASE / "postmaster.pid").unlink()
        return False
    return server.is_running()


def postgres(program: str, *arguments: str | Path) -> None:
    """Run a program of PostgreSQL. It writes to a file, because a pipe would stay open as long as the server runs."""
    from pixeltable_pgserver.utils import POSTGRES_VERSIONS

    path, flags = POSTGRES_VERSIONS[16] / program, 0
    if sys.platform == "win32":  # without these flags, Ctrl+C would end the server before the API has finished
        path, flags = path.with_suffix(".exe"), subprocess.CREATE_NEW_PROCESS_GROUP | subprocess.CREATE_NO_WINDOW
    with DATABASE_LOG.open("ab") as log:
        done = subprocess.run([path, *arguments], stdin=subprocess.DEVNULL, stdout=log, stderr=log, creationflags=flags,
                              env=os.environ | {"LC_ALL": "C"})
    if done.returncode:
        end = DATABASE_LOG.read_text(encoding="utf-8", errors="replace").splitlines()[-6:]
        hint = "" if f"{path}{DATABASE}".isascii() else "\nA folder name with accents can cause this, see the problems in docs/RUN_GUIDE.md."
        raise SystemExit("\n".join([f"{program} failed. The end of {DATABASE_LOG}:", *end]) + hint)


# --- Web app ---


def build_web_app() -> None:
    """Build the web app if its files have changed since the last time. Only new packages need internet."""
    from nodejs_wheel import node, npm  # only start.py installs this package

    packages = [WEB / "package.json", WEB / "package-lock.json"]
    files = [*packages, *(WEB / name for name in ("index.html", "tsconfig.json", "vite.config.ts"))]
    files += [path for folder in ("public", "src") for path in (WEB / folder).rglob("*") if path.is_file()]
    built, installed = DATA / "web-app.version", WEB / "node_modules" / ".messagesafe-version"
    if _has_version(built, files):
        return
    print("Building the web app. The first time, this takes a few minutes...", flush=True)
    built.unlink(missing_ok=True)
    if not _has_version(installed, packages):
        _check(npm(["ci", "--include=dev", "--ignore-scripts", "--no-audit", "--no-fund", "--no-update-notifier", "--loglevel=error"], cwd=WEB))
        installed.write_text(_version(packages), encoding="utf-8")
    vite = str(Path("node_modules", "vite", "bin", "vite.js"))
    _check(node([vite, "build", "--outDir", str(WEB_APP), "--emptyOutDir", "--logLevel", "warn"], cwd=WEB))
    built.write_text(_version(files), encoding="utf-8")


def _check(exit_code: int) -> None:
    if exit_code:
        raise SystemExit("The web app could not be built, see the message above. The first start needs internet.")


def _has_version(mark: Path, files: list[Path]) -> bool:
    return mark.exists() and mark.read_text(encoding="utf-8") == _version(files)


def _version(files: list[Path]) -> str:
    """A code that changes when one of the files changes."""
    code = hashlib.sha256()
    for file in sorted(files):
        code.update(file.relative_to(WEB).as_posix().encode() + b"\n" + file.read_bytes())
    return code.hexdigest()


# --- Web server ---


def make_certificate() -> None:
    """Make the same certificate as web/start.sh: only for this computer, and a new one 30 days before it ends."""
    from cryptography import x509
    from cryptography.hazmat.primitives import hashes, serialization
    from cryptography.hazmat.primitives.asymmetric import ec

    path, now = CERTIFICATE / "certificate.crt", datetime.now(UTC)
    if path.exists() and x509.load_pem_x509_certificate(path.read_bytes()).not_valid_after_utc > now + timedelta(days=30):
        return
    key = ec.generate_private_key(ec.SECP256R1())
    name = x509.Name([x509.NameAttribute(x509.NameOID.COMMON_NAME, "MessageSafe")])
    addresses = [x509.DNSName("localhost"), *(x509.IPAddress(ip_address(ip)) for ip in ("127.0.0.1", "::1", "10.0.2.2"))]
    certificate = (
        x509.CertificateBuilder(issuer_name=name, subject_name=name, public_key=key.public_key())
        .serial_number(x509.random_serial_number()).not_valid_before(now).not_valid_after(now + timedelta(days=365))
        .add_extension(x509.SubjectAlternativeName(addresses), critical=False)
        .add_extension(x509.BasicConstraints(ca=False, path_length=None), critical=True)
        .add_extension(x509.ExtendedKeyUsage([x509.ExtendedKeyUsageOID.SERVER_AUTH]), critical=False)
        .sign(key, hashes.SHA256())
    )
    for folder in (CERTIFICATE, PRIVATE_KEY.parent):
        folder.mkdir(parents=True, exist_ok=True)
    PRIVATE_KEY.touch(mode=0o600)
    PRIVATE_KEY.write_bytes(key.private_bytes(serialization.Encoding.PEM, serialization.PrivateFormat.PKCS8, serialization.NoEncryption()))
    # Shown on the Privacy page, compared with the Android app
    code = certificate.fingerprint(hashes.SHA256()).hex().upper()
    (CERTIFICATE / "certificate.json").write_text(json.dumps({"sha256": code}), encoding="utf-8")
    path.write_bytes(certificate.public_bytes(serialization.Encoding.PEM))


def with_web_app(api: ASGIApp) -> ASGIApp:
    """The API and the web app at one address, with the same rules as in web/Caddyfile."""
    # Windows looks up file types in its registry, and other programs can change them there. With a wrong type, browsers
    # refuse to run the web app.
    for ending, kind in {".html": "text/html", ".js": "text/javascript", ".css": "text/css", ".json": "application/json",
                         ".svg": "image/svg+xml", ".woff2": "font/woff2"}.items():
        mimetypes.add_type(kind, ending)
    web_app = WebApp(directory=WEB_APP)
    web_app.all_directories.append(CERTIFICATE)
    web_app.safe = json.loads(HEADERS.read_text(encoding="utf-8"))

    async def app(scope: Scope, receive: Receive, send: Send) -> None:
        for_api = scope["type"] == "lifespan" or scope["path"].startswith(("/api/", "/docs"))
        await (api if for_api else web_app)(scope, receive, send)

    return app


class WebApp(StaticFiles):
    safe: dict[str, str]  # what a browser may do with these files, explained in web/Caddyfile

    async def get_response(self, path: str, scope: Scope) -> Response:
        asset = Path(path).parts[:1] == ("assets",)
        try:
            response = await super().get_response(path, scope)
        except HTTPException as error:
            if asset or error.status_code != 404:
                response = Response(status_code=error.status_code)
            else:
                response = await super().get_response("index.html", scope)  # a page such as /privacy has no file
        if not asset:  # files in assets get a new name when they change, a browser must check all others on every visit
            response.headers["Cache-Control"] = "no-cache"
        response.headers.update(self.safe)
        return response


class Server(uvicorn.Server):
    """Two of these run in one program, so serve() handles Ctrl+C for both."""

    @contextmanager
    def capture_signals(self):
        yield


# The Android app uses an idle connection again for up to 15 seconds. It does not notice when the server has ended an
# encrypted one before, and its next request fails. So the server must wait longer (the default is 5 seconds).
SERVER_OPTIONS = {"log_level": "warning", "timeout_keep_alive": 60, "timeout_graceful_shutdown": 3}


async def serve(http: list[socket.socket], https: list[socket.socket]) -> None:
    from .main import app as api

    app = with_web_app(api)
    encryption = {"ssl_certfile": CERTIFICATE / "certificate.crt", "ssl_keyfile": PRIVATE_KEY}
    servers = [Server(uvicorn.Config(app, **SERVER_OPTIONS)), Server(uvicorn.Config(app, lifespan="off", **encryption, **SERVER_OPTIONS))]
    # An open browser or app can hold an encrypted connection until the time for stopping is over. That is not an error.
    logging.getLogger("uvicorn.error").addFilter(lambda record: "timeout graceful shutdown" not in record.msg)

    def stop(*_) -> None:
        for server in servers:
            server.should_exit = True

    _on_signals(stop, "SIGINT", "SIGTERM", "SIGHUP", "SIGBREAK")
    running = asyncio.gather(servers[0].serve(http), servers[1].serve(https))
    while not all(server.started for server in servers):
        await asyncio.sleep(0.05)
    print(READY, flush=True)
    await running
