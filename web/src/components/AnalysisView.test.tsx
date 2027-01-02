import { cleanup, render, screen, within } from "@testing-library/react";
import { afterEach, expect, test } from "vitest";
import type { Analysis } from "../api/client";
import { LanguageProvider } from "../i18n";
import { AnalysisView } from "./AnalysisView";
import { marksOf, split } from "./MessageText";

afterEach(cleanup);

const both = (en: string) => ({ en, vi: `${en} (vi)` });

function analysis(change: { text?: string | null; spam?: Partial<Analysis["spam"]>; warnings?: Partial<Analysis["warnings"]> } = {}): Analysis {
  return {
    text: "😀 Claim your free prize now",
    language: "en",
    spam: {
      level: "high",
      score: 97,
      probability: 0.97,
      why_insufficient: null,
      phrases: [
        { text: "free prize", weight: 2, spans: [{ start: 14, end: 24 }] },
        { text: "now", weight: -0.5, spans: [{ start: 25, end: 28 }] },
      ],
      start: -1,
      rest: 3,
      scores: { nb: 96, logreg: 97, svm: 95 },
      ...change.spam,
    },
    warnings: { active: true, points: 3, warning_from: 3, signs: [{ id: "prize", weight: 3, title: both("Promises a prize"), reason: both("You cannot win."), spans: [{ start: 3, end: 24 }] }], ...change.warnings },
    recommendation: { id: "caution_verify", title: both("Caution: check the source"), advice: { en: ["Do not reply."], vi: [] } },
    low: 0.1,
    high: 0.9,
    versions: { model: "logreg", model_version: "v1", dataset_version: "uci-sms-v1", ruleset_version: "v1" },
    ...("text" in change ? { text: change.text ?? null } : {}),
  };
}

const show = (value: Analysis) => render(<LanguageProvider><AnalysisView analysis={value} /></LanguageProvider>);

test("overlapping marks cut the message into pieces that still add up to it", () => {
  const a = analysis();
  const pieces = split(a.text ?? "", marksOf(a));
  expect(pieces.map((p) => p.text).join("")).toBe(a.text);
  expect(pieces.map((p) => [p.text, p.sign, p.spam])).toEqual([
    ["😀 ", false, false], // the emoji counts as two positions, and the marks after it still fit
    ["Claim your ", true, false],
    ["free prize", true, true],
    [" ", false, false],
    ["now", false, false],
  ]);
});

test("a message with a low score is not colored as if it were spam", () => {
  const kinds = marksOf(analysis({ spam: { level: "low", score: 2 } })).map((m) => m.kind);
  expect(kinds).toEqual(["other", "other", "sign"]);
});

test("the explanation adds up to the score", () => {
  show(analysis());
  const total = screen.getByRole("rowheader", { name: "Total" }).closest("tr");
  expect(within(total as HTMLElement).getByRole("cell").textContent).toBe("+3.50"); // -1 + 2 - 0.5 + 3
});

test("without enough evidence there is a reason instead of a number, and the warning signs stay", () => {
  show(analysis({ spam: { level: "insufficient", score: null, probability: null, why_insufficient: "not_english", phrases: [], start: null, rest: null, scores: {} } }));
  const score = within(screen.getByRole("region", { name: "Spam score" }));
  expect(score.getByText("Not enough evidence")).toBeTruthy();
  expect(score.getByText(/only knows English/)).toBeTruthy();
  expect(score.queryByText("/ 100")).toBeNull();
  expect(screen.getByText("“Claim your free prize”")).toBeTruthy();
});

test("a cleared message shows the result without quoting the text", () => {
  show(analysis({ text: null }));
  expect(screen.getByText(/text was cleared/)).toBeTruthy();
  expect(screen.getByText("Promises a prize")).toBeTruthy();
  expect(screen.queryByText(/Claim your/)).toBeNull();
});
