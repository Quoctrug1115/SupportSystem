"""The start without Docker: what it serves, and when it builds or creates something again."""

import hashlib
import json
import mimetypes
import re
import socket
import ssl
import sys
import tomllib
from datetime import datetime, timedelta
from types import SimpleNamespace

import pytest
from starlette.responses import PlainTextResponse
from starlette.testclient import TestClient

from messagesafe.api import local
from messagesafe.paths import ROOT


@pytest.fixture(autouse=True)
def folders(tmp_path, monkeypatch):
    for name, folder in {"WEB": "web", "DATA": "data", "WEB_APP": "data/web-app", "CERTIFICATE": "data/public"}.items():
        monkeypatch.setattr(local, name, tmp_path / folder)
        (tmp_path / folder).mkdir(parents=True, exist_ok=True)
    monkeypatch.setattr(local, "PRIVATE_KEY", tmp_path / "data/private/certificate.key")


def test_start_py_has_the_packages_of_the_api():
    header = (ROOT / "start.py").read_text(encoding="utf-8").split("# ///")[1].splitlines()[1:]
    packages = tomllib.loads("\n".join(line[2:] for line in header))["dependencies"]
    project = tomllib.loads((ROOT / "backend/pyproject.toml").read_text(encoding="utf-8"))["project"]
    assert set(project["dependencies"]) <= set(packages)

    lock = tomllib.loads((ROOT / "start.py.lock").read_text(encoding="utf-8"))
    locked = {package["name"]: package["version"] for package in lock["package"]}
    wanted = dict(re.fullmatch(r"([\w-]+)(?:\[\w+])?==(.+)", package).groups() for package in packages)
    assert wanted.items() <= locked.items(), "run: uv lock --script start.py"


def test_the_web_app_and_the_api_share_one_address():
    (local.WEB_APP / "index.html").write_text("the web app")
    (local.WEB_APP / "assets").mkdir()
    (local.WEB_APP / "assets" / "app.js").write_text("run()")
    (local.CERTIFICATE / "certificate.json").write_text("{}")
    mimetypes.add_type("text/plain", ".js")  # as some programs leave it on Windows
    browser = TestClient(local.with_web_app(PlainTextResponse("the API")))
    safe = json.loads(local.HEADERS.read_text(encoding="utf-8"))

    for page in ("/", "/privacy", "/model-lab/results"):
        answer = browser.get(page)
        assert (answer.text, answer.headers["cache-control"]) == ("the web app", "no-cache")
        assert {name: answer.headers[name] for name in safe} == safe
    script = browser.get("/assets/app.js")
    assert script.headers["content-type"].startswith("text/javascript") and "cache-control" not in script.headers
    assert browser.get("/assets/old.js").status_code == 404
    assert browser.get("/certificate.json").json() == {}
    assert browser.get("/api/v1/health").text == browser.get("/docs").text == "the API"
    assert browser.post("/privacy").status_code == 405


def test_the_web_server_in_docker_sends_the_same_headers():
    caddyfile = (ROOT / "web" / "Caddyfile").read_text(encoding="utf-8")
    sent = dict(re.findall(r'^\t\t([\w-]+) "(.+)"$', caddyfile.split("(safe) {")[1].split("\n}")[0], re.MULTILINE))
    assert sent == json.loads(local.HEADERS.read_text(encoding="utf-8"))
    assert caddyfile.count("import safe") == caddyfile.count("file_server") == 2  # for everything that Caddy serves itself


def test_the_web_app_is_built_only_after_a_change(monkeypatch):
    calls = []
    monkeypatch.setitem(sys.modules, "nodejs_wheel", SimpleNamespace(
        npm=lambda arguments, cwd: calls.append("packages") or (local.WEB / "node_modules").mkdir(exist_ok=True) or 0,
        node=lambda arguments, cwd: calls.append("build") or 0))
    for name in ("package.json", "package-lock.json", "index.html", "tsconfig.json", "vite.config.ts", "src/main.tsx", "public/icon.svg"):
        (local.WEB / name).parent.mkdir(exist_ok=True)
        (local.WEB / name).write_text("1")

    def start(changed_file=None):
        calls.clear()
        if changed_file:
            (local.WEB / changed_file).write_text("2")
        local.build_web_app()
        return list(calls)

    assert start() == ["packages", "build"]
    assert start() == []
    assert start("src/main.tsx") == ["build"]
    assert start("package-lock.json") == ["packages", "build"]


def test_a_failed_build_is_tried_again(monkeypatch):
    for name in ("package.json", "package-lock.json", "index.html", "tsconfig.json", "vite.config.ts"):
        (local.WEB / name).write_text("1")
    monkeypatch.setitem(sys.modules, "nodejs_wheel", SimpleNamespace(npm=lambda arguments, cwd: 1, node=None))
    for _ in range(2):
        with pytest.raises(SystemExit, match="needs internet"):
            local.build_web_app()


def test_the_certificate_is_kept_until_it_is_about_to_end(monkeypatch):
    pytest.importorskip("cryptography", reason="run `make setup` again")
    path = local.CERTIFICATE / "certificate.crt"
    local.make_certificate()
    first = path.read_text()
    code = json.loads((local.CERTIFICATE / "certificate.json").read_text())["sha256"]
    assert code == hashlib.sha256(ssl.PEM_cert_to_DER_cert(first)).hexdigest().upper()
    ssl.create_default_context(ssl.Purpose.CLIENT_AUTH).load_cert_chain(path, local.PRIVATE_KEY)  # they belong together
    if sys.platform != "win32":
        assert local.PRIVATE_KEY.stat().st_mode & 0o077 == 0, "others could read the private key"

    local.make_certificate()
    assert path.read_text() == first

    class NextYear(datetime):
        @classmethod
        def now(cls, tz=None):
            return datetime.now(tz) + timedelta(days=340)

    monkeypatch.setattr(local, "datetime", NextYear)
    local.make_certificate()
    assert path.read_text() != first


def test_the_server_keeps_idle_connections_longer_than_the_app():
    assert local.SERVER_OPTIONS["timeout_keep_alive"] > 15


def test_a_used_port_gives_a_message_that_helps():
    with socket.socket() as other:
        other.bind(("127.0.0.1", 0))
        other.listen()
        with pytest.raises(SystemExit, match="stop it first"):
            local.open_port("127.0.0.1", other.getsockname()[1])


def test_files_are_always_read_and_written_as_utf8():
    """Windows has another default, which breaks the Vietnamese texts."""
    for path in (ROOT / "backend" / "messagesafe").rglob("*.py"):
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), start=1):
            assert not re.search(r"\.(read|write)_text\((?!.*encoding=)", line), f"{path.name}, line {number}"
