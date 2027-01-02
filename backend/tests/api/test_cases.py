import csv
import io

import pytest

from messagesafe.samples import load_samples

SCAM = "URGENT! You won a £1000 prize. Call 09061701461 now"


def test_saved_result_equals_what_the_user_saw(viewer):
    for sample in load_samples():
        seen = viewer.ok("POST", "/analyze", json={"text": sample.text})
        saved = viewer.ok("POST", "/cases", json={"text": sample.text})["analysis"]
        assert (saved["spam"]["score"], saved["spam"]["level"], saved["spam"]["scores"]) == (seen["spam"]["score"], seen["spam"]["level"], seen["spam"]["scores"])
        assert [s["id"] for s in saved["warnings"]["signs"]] == [s["id"] for s in seen["warnings"]["signs"]]
        assert saved["recommendation"] == seen["recommendation"]


def test_explanation_adds_up_to_the_score(viewer):
    import math

    spam = viewer.ok("POST", "/analyze", json={"text": SCAM})["spam"]
    total = spam["start"] + spam["rest"] + sum(p["weight"] for p in spam["phrases"])
    assert 1 / (1 + math.exp(-total)) == pytest.approx(spam["probability"])


def test_highlight_positions_work_in_javascript_and_dart(viewer):
    result = viewer.ok("POST", "/analyze", json={"text": f"😀🎉 {SCAM}"})
    units = result["text"].encode("utf-16-le")  # 2 bytes per unit, like JavaScript and Dart strings
    marked = {units[2 * x["start"] : 2 * x["end"]].decode("utf-16-le") for sign in result["warnings"]["signs"] for x in sign["spans"]}
    assert marked == {"URGENT", "won a £1000 prize"}


def test_demo_scenarios(viewer):
    expected = {"A": ("low", False, "no_action"), "B1": ("high", True, "caution_verify"), "B2": ("insufficient", False, "review"), "B3": ("insufficient", True, "verify_source")}
    samples = {s["scenario"]: s for s in viewer.ok("GET", "/samples") if s["scenario"]}
    assert {k: (s["level"], s["warned"], s["recommendation"]) for k, s in samples.items()} == expected
    assert samples["B3"]["source"] == "made_up" and samples["B3"]["label"] is None


def test_a_case_keeps_its_result_when_the_rules_change(viewer, admin):
    before = viewer.ok("POST", "/cases", json={"text": SCAM})
    admin.ok("PUT", "/rules", json={"based_on": "v1", "rules": {"prize": {"enabled": False, "weight": 3}}, "note": "test"})
    assert viewer.ok("GET", f"/cases/{before['id']}") == before
    after = viewer.ok("POST", "/cases", json={"text": SCAM})
    assert before["warned"] and before["analysis"]["versions"]["ruleset_version"] == "v1"
    assert not after["warned"] and after["analysis"]["versions"]["ruleset_version"] == "v1-r2"


def test_saving_a_message_from_a_run_uses_the_settings_of_that_run(analyst):
    run = analyst.ok("POST", "/runs", json={"low": 0.5, "high": 0.5, "model": "nb"})
    item = analyst.ok("GET", f"/runs/{run['id']}/items", params={"level": "high"})["items"][0]
    case = analyst.ok("POST", "/cases", json={"run_id": run["id"], "position": item["position"]})
    assert (case["run_code"], case["score"], case["level"]) == (run["code"], item["score"], item["level"])
    assert (case["analysis"]["low"], case["analysis"]["high"], case["analysis"]["versions"]["model"]) == (0.5, 0.5, "nb")


@pytest.mark.parametrize("body", [{}, {"text": "a", "sample_id": "S01"}, {"run_id": 1}, {"position": 1}, {"text": "   "}, {"text": "a", "score": 5}])
def test_unclear_requests_are_refused(viewer, body):
    assert viewer.post("/cases", json=body).status_code == 422


def test_filters_pages_and_summary(viewer):
    ids = [viewer.ok("POST", "/cases", json={"sample_id": s.id})["id"] for s in load_samples()]
    viewer.ok("PATCH", f"/cases/{ids[0]}", json={"decision": "safe", "note": "I know the sender"})
    everything = viewer.ok("GET", "/cases", params={"page_size": 100})["items"]
    assert [c["id"] for c in everything] == ids[::-1]
    for key in ("level", "language", "decision", "warned"):
        for value in {c[key] for c in everything}:
            found = viewer.ok("GET", "/cases", params={key: value, "page_size": 100})
            assert [c["id"] for c in found["items"]] == [c["id"] for c in everything if c[key] == value]
            assert found["total"] == len(found["items"])
    pages = [viewer.ok("GET", "/cases", params={"page": p, "page_size": 5}) for p in (1, 2, 3, 4, 5)]
    assert [c["id"] for p in pages for c in p["items"]] == ids[::-1] and {p["total"] for p in pages} == {len(ids)}
    assert viewer.ok("GET", "/cases/summary") == {
        "total": len(ids), "spam_signals": sum(c["level"] == "high" for c in everything),
        "needs_review": sum(c["level"] in ("uncertain", "insufficient") for c in everything),
        "scam_warnings": sum(c["warned"] for c in everything), "pending": len(ids) - 1,
    }


def test_export_is_a_safe_decision_log(viewer):
    viewer.ok("POST", "/cases", json={"text": SCAM, "decision": "spam", "note": '=HYPERLINK("http://x.example.com","click")'})
    viewer.ok("POST", "/cases", json={"sample_id": "S04", "note": "Đã gọi ngân hàng"})
    answer = viewer.get("/cases/export.csv")
    assert answer.content.startswith(b"\xef\xbb\xbf")  # Excel needs this to show Vietnamese
    rows = list(csv.DictReader(io.StringIO(answer.content.decode("utf-8-sig"))))
    assert [(r["spam_level"], r["decision"], r["source"]) for r in rows] == [("high", "spam", "typed"), ("insufficient", "pending", "made-up sample")]
    assert rows[0]["reason"].startswith("'=")  # Excel shows it as text instead of running it
    assert rows[1]["reason"] == "Đã gọi ngân hàng"
    assert "prize" not in answer.text.replace("prize urgency", "")  # only the rule name, never the message
