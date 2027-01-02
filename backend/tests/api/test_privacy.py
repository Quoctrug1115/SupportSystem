"""Nothing private is stored, logged or shown to others."""

import base64
import hashlib
import logging
import re

from sqlalchemy import text

from .conftest import tables_containing

MARKER = "zebrafinch"  # a word that appears nowhere else
PRIVATE = f"Hi {MARKER}, call 0987 111 222 or mail lan.nguyen@example.com, code 482913, see https://lan-shop.example.com/x"


def test_analyzing_leaves_no_trace(viewer, db, caplog):
    caplog.set_level(logging.DEBUG)
    assert viewer.post("/analyze", json={"text": PRIVATE}).status_code == 200
    assert viewer.post("/analyze", json={"text": PRIVATE, "model": "unknown"}).status_code == 422
    assert tables_containing(db, MARKER) == []
    assert MARKER not in caplog.text
    assert "analy" not in " ".join(db.scalars(text("SELECT action FROM audit_log")))


def test_error_answers_do_not_repeat_the_message(viewer):
    answer = viewer.post("/analyze", json={"text": MARKER * 300})
    assert answer.status_code == 422 and MARKER not in answer.text
    assert "2000 characters" in answer.json()["detail"]


def test_saving_masks_personal_details(viewer, db):
    secrets = ("987 111 222", "0987111222", "lan.nguyen", "482913", "lan-shop")
    before = {secret: tables_containing(db, secret) for secret in secrets}  # some also occur in the samples of the project
    case = viewer.ok("POST", "/cases", json={"text": PRIVATE, "note": "Lan called from 0987111222"})
    assert case["text"] == f"Hi {MARKER}, call [PHONE] or mail [EMAIL], code [CODE], see [LINK]"
    assert case["note"] == "Lan called from [PHONE]"
    assert {secret: tables_containing(db, secret) for secret in secrets} == before


def test_clearing_removes_the_text_but_keeps_the_decision(viewer, db):
    made = viewer.ok("POST", "/cases", json={"text": f"URGENT! {MARKER} you won a prize, call 0912345678 now", "decision": "spam", "note": "looks fake"})
    assert tables_containing(db, MARKER) == ["cases"]
    cleared = viewer.ok("POST", f"/cases/{made['id']}/clear")
    assert tables_containing(db, MARKER) == []
    assert cleared["text"] is None and cleared["analysis"]["text"] is None and cleared["analysis"]["spam"]["phrases"] == []
    assert all(sign["spans"] == [] for sign in cleared["analysis"]["warnings"]["signs"])
    for field in ("score", "level", "warned", "recommendation", "decision", "note"):
        assert cleared[field] == made[field]


def test_deleting_removes_the_whole_case(viewer, db):
    case = viewer.ok("POST", "/cases", json={"text": f"hello {MARKER}"})
    assert viewer.delete(f"/cases/{case['id']}").status_code == 204
    assert db.scalar(text("SELECT count(*) FROM cases")) == 0
    assert viewer.get(f"/cases/{case['id']}").status_code == 404


def test_cases_are_private_even_from_the_admin(viewer, admin):
    path = f"/cases/{viewer.ok('POST', '/cases', json={'text': f'hello {MARKER}'})['id']}"
    for method, url, body in (("GET", path, None), ("PATCH", path, {"decision": "safe"}), ("POST", f"{path}/clear", None), ("DELETE", path, None)):
        assert admin.request(method, url, json=body).status_code == 404, method
    assert admin.ok("GET", "/cases")["total"] == 0
    assert admin.ok("GET", "/cases/summary")["total"] == 0
    assert "MSG-" not in admin.get("/cases/export.csv").text
    assert viewer.get(path).json()["decision"] == "pending"


def test_audit_log_has_no_message_text_or_notes(viewer, analyst, admin):
    case = viewer.ok("POST", "/cases", json={"text": f"hello {MARKER}", "note": f"note {MARKER}"})
    viewer.ok("PATCH", f"/cases/{case['id']}", json={"note": f"again {MARKER}", "decision": "safe"})
    viewer.get("/cases/export.csv")
    viewer.ok("POST", f"/cases/{case['id']}/clear")
    viewer.delete(f"/cases/{case['id']}")
    analyst.ok("POST", "/runs", json={"note": f"run {MARKER}"})
    log = admin.get("/audit", params={"page_size": 100})
    assert MARKER not in log.text
    assert [e["action"] for e in reversed(log.json()["items"]) if e["username"] == "viewer"] == \
        ["signed_in", "case_saved", "case_updated", "cases_exported", "case_cleared", "case_deleted"]


def test_answers_are_never_cached(viewer):
    assert viewer.get("/cases").headers["cache-control"] == "no-store"


def test_browsers_treat_answers_as_data_and_run_only_the_script_of_the_docs_page(server, viewer):
    for answer in (viewer.get("/cases"), viewer.get("/cases/0"), server.get("/api/openapi.json")):
        assert answer.headers["content-security-policy"] == "default-src 'none'; frame-ancestors 'none'"
        assert answer.headers["x-content-type-options"] == "nosniff"
    page = server.get("/docs")
    script = re.findall(r"<script>(.*?)</script>", page.text, re.DOTALL)
    assert len(script) == 1  # the only one without a file
    code = base64.b64encode(hashlib.sha256(script[0].encode()).digest()).decode()
    assert f"script-src 'self' 'sha256-{code}';" in page.headers["content-security-policy"]
    assert page.headers["x-frame-options"] == "DENY"
