import csv
import io
import json

import pytest

from messagesafe.paths import ARTIFACTS_DIR
from messagesafe.rules import RULES_VERSION as V


def test_same_settings_give_the_same_result(analyst):
    demo = analyst.ok("GET", "/runs/1")
    again = analyst.ok("POST", "/runs", json=demo["settings"])
    assert again["fingerprint"] == demo["fingerprint"] and again["same_result_as"] == "RUN-001"
    other = analyst.ok("POST", "/runs", json={"seed": 7})
    assert other["fingerprint"] != demo["fingerprint"] and other["same_result_as"] is None


def test_summary_matches_the_stored_messages(analyst):
    run = analyst.ok("POST", "/runs", json={"size": 300, "low": 0.02, "high": 0.98})
    count = lambda **filters: analyst.ok("GET", f"/runs/{run['id']}/items", params=filters)["total"]
    assert count() == run["summary"]["messages"] == 300
    assert {level: count(level=level) for level in run["summary"]["levels"]} == run["summary"]["levels"]
    assert count(warned=True) == run["summary"]["scam_warnings"]


def test_the_explanation_of_every_message_matches_its_stored_result(analyst):
    run = analyst.ok("POST", "/runs", json={"size": 60, "spam_rate": 0.5, "model": "svm", "low": 0.3, "high": 0.7})
    for item in analyst.ok("GET", f"/runs/{run['id']}/items", params={"page_size": 60})["items"]:
        analysis = analyst.ok("GET", f"/runs/{run['id']}/items/{item['position']}")["analysis"]
        assert (analysis["spam"]["level"], analysis["spam"]["score"], analysis["warnings"]["points"], analysis["recommendation"]["id"]) == \
            (item["level"], item["score"], item["points"], item["recommendation"])


def test_what_if_comparison(analyst):
    what_if = analyst.ok("POST", "/runs", json={"low": 0.5, "high": 0.5, "parent_id": 1})
    assert what_if["parent_code"] == "RUN-001"
    result = analyst.ok("GET", "/runs/compare", params={"a": 1, "b": what_if["id"]})
    assert len(result["differences"]) == result["a"]["summary"]["levels"]["uncertain"] > 0
    assert {d["a"]["level"] for d in result["differences"]} == {"uncertain"}
    assert analyst.ok("GET", "/runs/compare", params={"a": 1, "b": 1})["differences"] == []


def test_comparisons_price_both_sides_the_same(analyst):
    costs = {"missed_spam": 10, "false_alarm": 10, "manual_review": 5}
    dear = analyst.ok("POST", "/runs", json={"costs": costs})  # the same decisions as the demo run, but reviews cost more
    result = analyst.ok("GET", "/runs/compare", params={"a": 1, "b": dear["id"]})
    assert result["differences"] == [] and result["cost_a"] == result["cost_b"] == dear["summary"]["cost_per_message"]
    assert result["a"]["summary"]["cost_per_message"] < result["cost_a"]
    sweep = analyst.ok("POST", "/runs/sweep", json={"a": {"costs": costs}, "b": {}, "seeds": 5})
    assert sweep["a"] == sweep["b"]


def test_runs_with_other_messages_cannot_be_compared(analyst):
    other = analyst.ok("POST", "/runs", json={"seed": 7})
    answer = analyst.get("/runs/compare", params={"a": 1, "b": other["id"]})
    assert answer.status_code == 422 and "different messages" in answer.json()["detail"]


@pytest.mark.parametrize("settings, reason", [
    ({"low": 0.9, "high": 0.1}, "must not be above"),
    ({"size": 1000, "spam_rate": 0.5}, "only 119 spam"),
    ({"size": 5}, "greater than or equal to 10"),
    ({"costs": {"missed_spam": 0}}, "greater than or equal to 0.1"),
])
def test_impossible_settings_get_a_clear_answer(analyst, settings, reason):
    answer = analyst.post("/runs", json=settings)
    assert answer.status_code == 422 and reason in answer.json()["detail"]


def test_sweep_and_thresholds(analyst):
    settings = {"low": 0.5, "high": 0.5}
    result = analyst.ok("POST", "/runs/sweep", json={"a": {}, "b": settings, "seeds": 6})
    assert all(len(result[side]["needs_review"]["values"]) == 6 for side in "ab")
    assert result["b"]["needs_review"]["values"][2] == analyst.ok("POST", "/runs", json={**settings, "seed": 3})["summary"]["needs_review"]
    advice = analyst.ok("POST", "/runs/thresholds", json={"costs": {"missed_spam": 20, "false_alarm": 5, "manual_review": 1}})
    assert (advice["suggested"]["low"], advice["suggested"]["high"]) == (0.05, 0.8)
    at = {point["threshold"]: point for point in advice["curve"]}
    assert at[0.8]["high"] == advice["suggested"]["cost_per_message"]
    assert advice["no_range"]["needs_review"] == advice["without_score"] == 28  # no threshold helps without a score


def test_only_the_owner_writes_the_note(analyst, admin):
    run = analyst.ok("POST", "/runs", json={})
    assert analyst.ok("PATCH", f"/runs/{run['id']}", json={"note": "Fewer reviews, same misses"})["note"] == "Fewer reviews, same misses"
    assert admin.patch(f"/runs/{run['id']}", json={"note": "x"}).status_code == 403
    assert analyst.patch("/runs/1", json={"note": "x"}).status_code == 403  # the demo run belongs to nobody


def test_runs_can_be_listed_by_owner(analyst, admin):
    mine, other = analyst.ok("POST", "/runs", json={})["id"], admin.ok("POST", "/runs", json={})["id"]
    listed = lambda owner: [r["id"] for r in analyst.ok("GET", "/runs", params={"owner": owner})["items"]]
    assert (listed("all"), listed("me"), listed("demo")) == ([other, mine, 1], [mine], [1])


def test_reset_deletes_only_your_own_things(analyst, viewer, admin):
    viewer.ok("POST", "/cases", json={"sample_id": "S01"})
    run = analyst.ok("POST", "/runs", json={})
    kept = viewer.ok("POST", "/cases", json={"run_id": run["id"], "position": 1})
    admin.ok("POST", "/runs", json={})
    analyst.ok("POST", "/cases", json={"sample_id": "S02"})
    assert analyst.ok("POST", "/reset") == {"cases": 1, "runs": 1}
    assert viewer.ok("GET", "/cases")["total"] == 2
    assert viewer.ok("GET", f"/cases/{kept['id']}")["run_id"] is None
    assert {r["owner"] for r in viewer.ok("GET", "/runs")["items"]} == {None, "Demo Admin"}


def test_runs_keep_the_rules_they_were_made_with(analyst, admin):
    warned = lambda run: analyst.ok("GET", f"/runs/{run}/items", params={"warned": True})["items"]
    first = warned(1)[0]
    admin.ok("PUT", "/rules", json={"based_on": V, "note": "all off",
                                   "rules": {r["id"]: {"enabled": False, "weight": r["weight"]} for r in admin.ok("GET", "/rules")["rules"]}})
    assert analyst.ok("GET", f"/runs/1/items/{first['position']}")["analysis"]["warnings"]["active"]
    new = analyst.ok("POST", "/runs", json={})
    assert warned(new["id"]) == [] and new["versions"]["ruleset_version"] == f"{V}-r2"


def test_rule_changes_are_checked_and_kept_as_history(admin):
    change = lambda based_on, rules, note="test": admin.put("/rules", json={"based_on": based_on, "rules": rules, "note": note})
    assert change(V, {"link": {"weight": 3}}).json()["version"] == f"{V}-r2"
    assert change(V, {"link": {"weight": 1}}).status_code == 409  # someone changed the rules since
    assert change(f"{V}-r2", {"link": {"weight": 3}}).json()["code"] == "nothing_changed"
    assert change(f"{V}-r2", {"nope": {"weight": 1}}).status_code == 422
    assert change(f"{V}-r2", {"link": {"weight": 9}}).status_code == 422
    assert change(f"{V}-r2", {"link": {"weight": 2}}, "back to normal").json()["version"] == f"{V}-r3"
    history = admin.ok("GET", "/rules/revisions")
    assert [(r["version"], r["settings"], r["author"]) for r in history] == \
        [(f"{V}-r3", {}, "Demo Admin"), (f"{V}-r2", {"link": {"weight": 3}}, "Demo Admin"), (V, {}, None)]


def test_run_export(analyst):
    rows = list(csv.DictReader(io.StringIO(analyst.get("/runs/1/export.csv").content.decode("utf-8-sig"))))
    assert len(rows) == 160 and {r["run"] for r in rows} == {"RUN-001"} and "text" not in rows[0]


def test_model_lab_shows_the_numbers_from_training(viewer):
    lab, metrics = viewer.ok("GET", "/models/current"), json.loads((ARTIFACTS_DIR / "v1" / "metrics.json").read_text(encoding="utf-8"))
    for split in ("validation", "test"):
        for model in lab[split]["models"]:
            source = metrics[split]["models"][model["key"]]
            assert all(model[k] == source[k] for k in ("macro_f1", "precision", "recall", "fpr", "confusion"))
            assert sum(model["confusion"].values()) == lab[split]["messages"]
            assert sum(count[label] for count in model["bands"].values() for label in ("ham", "spam")) == lab[split]["messages"]
            assert model["bands"]["insufficient"]["ham"] > 0  # these messages get no score, but still need a person


def test_migrations_match_the_tables(database):
    from alembic import command

    from messagesafe.api.seed import alembic_config

    command.check(alembic_config())
