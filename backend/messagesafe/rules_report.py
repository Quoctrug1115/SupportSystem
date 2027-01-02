"""What the whole system says about the UCI messages, not only the model. Run: python -m messagesafe.rules_report

`bands` counts the levels that the app shows for each model, with the messages that get no score because
there is not enough evidence.

UCI labels say ham or spam, not fraud. So this measures only one thing about the rules: how often
they bother people with a warning about a normal message. It does not measure how many scams they
catch. The rules were written while reading the train and validation sets; test is the clean number.
"""

import json
from collections import Counter

from .analyze import LEVELS, Analyzer
from .dataset import load_processed
from .paths import ARTIFACTS_DIR


def measure(analyzer: Analyzer, messages) -> dict:
    results = [(label, analyzer.analyze(text)) for label, text in zip(messages["label"], messages["text"])]
    report = {}
    for label in ("ham", "spam"):
        group = [a for l, a in results if l == label]
        report[label] = {
            "messages": len(group),
            "warned": sum(a.warnings.active for a in group),
            "signs": dict(sorted(Counter(s.id for a in group for s in a.warnings.signs).items())),
            "levels": dict(sorted(Counter(a.spam.level for a in group).items())),
            "recommendations": dict(sorted(Counter(a.recommendation for a in group).items())),
        }
    report["bands"] = {}
    for key in analyzer.models:
        count = Counter((analyzer.analyze(text, key).spam.level, label) for label, text in zip(messages["label"], messages["text"]))
        report["bands"][key] = {level: {label: count[level, label] for label in ("ham", "spam")} for level in LEVELS}
    return report


def main() -> None:
    analyzer, data = Analyzer.load(), load_processed()
    report = {"ruleset": analyzer.rules.version, "model": analyzer.default,
              **{split: measure(analyzer, data[data["split"] == split]) for split in ("validation", "test")}}
    path = ARTIFACTS_DIR / "v1" / "rules_report.json"
    path.write_text(json.dumps(report, indent=1) + "\n", encoding="utf-8")

    for split in ("validation", "test"):
        ham, spam = report[split]["ham"], report[split]["spam"]
        print(f"{split}: {ham['messages']} ham, {spam['messages']} spam")
        print(f"  scam warning shown on   {ham['warned']} ham ({ham['warned'] / ham['messages']:.2%} false alarms), {spam['warned']} spam")
        print(f"  not enough evidence     {ham['levels'].get('insufficient', 0)} ham, {spam['levels'].get('insufficient', 0)} spam")
    print("\nSigns found in the test set       ham   spam")
    for rule in analyzer.rules.rules:
        print(f"  {rule.id:<18} weight {rule.weight}   {report['test']['ham']['signs'].get(rule.id, 0):>4}   {report['test']['spam']['signs'].get(rule.id, 0):>4}")
    print("\nSpam is not the same as fraud, so the spam column is not a detection rate.")
    print(f"Saved to {path}")


if __name__ == "__main__":
    main()
