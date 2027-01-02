// The full result for one message. The spam score and the scam warning are two separate blocks,
// because the system never mixes them.

import { CircleCheck, Info, OctagonAlert, ShieldAlert, TriangleAlert } from "lucide-react";
import { useState } from "react";
import type { Analysis, Level, Recommendation } from "../api/client";
import { useI18n, useText } from "../i18n";
import { number, signed } from "../lib/format";
import { MessageText, SHOWN_PHRASES } from "./MessageText";
import { LEVEL_STYLE, LevelChip, WarningChip } from "./results";
import { cx } from "./ui";

const BANNER: Record<Recommendation, { color: string; icon: typeof Info }> = {
  no_action: { color: "bg-low-tint text-low", icon: CircleCheck },
  review: { color: "bg-unsure-tint text-unsure", icon: TriangleAlert },
  verify_source: { color: "bg-high-tint text-high", icon: ShieldAlert },
  caution: { color: "bg-high-tint text-high", icon: OctagonAlert },
  caution_verify: { color: "bg-high-tint text-high", icon: ShieldAlert },
};

export function AnalysisView({ analysis }: { analysis: Analysis }) {
  const { code, t } = useI18n();
  const [active, setActive] = useState<string | null>(null);
  const { color, icon: Icon } = BANNER[analysis.recommendation.id];
  return (
    <div className="space-y-5">
      <p className={cx("flex items-center gap-2 rounded-lg px-3 py-2 font-bold", color)}>
        <Icon className="size-5 shrink-0" aria-hidden />
        {analysis.recommendation.title[code]}
      </p>
      <MessageText analysis={analysis} active={active} />
      <SpamScore analysis={analysis} active={active} onActive={setActive} />
      <WarningSigns analysis={analysis} onActive={setActive} />
      <section>
        <h3 className="mb-1.5 font-semibold">{t.result.whatToDo}</h3>
        <ul className="list-disc space-y-1 pl-5">
          {analysis.recommendation.advice[code].map((line) => (
            <li key={line}>{line}</li>
          ))}
        </ul>
      </section>
    </div>
  );
}

function SpamScore({ analysis, active, onActive }: { analysis: Analysis; active: string | null; onActive: (id: string | null) => void }) {
  const t = useText();
  const { spam, low, high, versions } = analysis;
  const strongest = Math.max(...spam.phrases.map((p) => Math.abs(p.weight)), 0.001);
  return (
    <section aria-label={t.result.spamScore}>
      <div className="flex items-end justify-between gap-3">
        <div>
          <h3 className="font-semibold">{t.result.spamScore}</h3>
          <p className={cx("text-4xl leading-tight font-bold", spam.score === null ? "text-none" : "text-ink")}>
            {spam.score ?? "—"}
            {spam.score !== null && <span className="ml-1 text-lg font-semibold text-soft">/ 100</span>}
          </p>
        </div>
        <LevelChip level={spam.level} />
      </div>
      {spam.score !== null ? (
        <ScoreBar score={spam.score} low={low} high={high} level={spam.level} />
      ) : (
        <p className="mt-1 text-soft">{t.why[spam.why_insufficient ?? "too_few_words"]}</p>
      )}
      <p className="mt-1.5 text-xs text-soft">{t.result.notVerdict}</p>

      {spam.phrases.length > 0 && (
        <>
          <h4 className="mt-4 mb-2 text-sm font-semibold">{t.result.influences}</h4>
          <ul className="space-y-0.5">
            {spam.phrases.slice(0, SHOWN_PHRASES).map((phrase) => (
              <li
                key={phrase.text}
                onMouseEnter={() => onActive(phrase.text)}
                onMouseLeave={() => onActive(null)}
                className={cx("grid grid-cols-[minmax(0,1fr)_8rem] items-center gap-2 rounded px-1 py-0.5 text-sm", active === phrase.text && "bg-page")}
              >
                <span className="truncate" title={phrase.text}>
                  {phrase.text}
                </span>
                <span className="relative block h-2.5" title={signed(phrase.weight, 2)}>
                  <span className="absolute inset-y-[-3px] left-1/2 w-px bg-line" />
                  <span
                    className={cx("absolute inset-y-0", phrase.weight > 0 ? "left-1/2 rounded-r bg-chart-2" : "right-1/2 rounded-l bg-chart-1")}
                    style={{ width: `${(50 * Math.abs(phrase.weight)) / strongest}%` }}
                  />
                  <span className="sr-only">{phrase.weight > 0 ? t.result.towardsSpam : t.result.towardsNormal}</span>
                </span>
              </li>
            ))}
          </ul>
          <p className="mt-1 grid grid-cols-[minmax(0,1fr)_8rem] gap-2 px-1 text-xs text-soft" aria-hidden>
            <span />
            <span className="flex justify-between">
              <span>{t.result.normal}</span>
              <span>{t.result.spam}</span>
            </span>
          </p>
          <ScoreSum analysis={analysis} />
        </>
      )}
      <ModelScores scores={spam.scores} used={versions.model} />
    </section>
  );
}

function ScoreBar({ score, low, high, level }: { score: number; low: number; high: number; level: Level }) {
  const t = useText();
  const ticks = [...new Set([low, high])];
  return (
    <div className="mt-2" role="img" aria-label={t.result.scoreBar(score, Math.round(100 * low), Math.round(100 * high))}>
      <div className="relative h-2.5 rounded-full bg-none-tint">
        <div className={cx("h-full rounded-full", LEVEL_STYLE[level].fill)} style={{ width: `${score}%` }} />
        {ticks.map((tick) => (
          <span key={tick} className="absolute -top-1 -bottom-1 w-0.5 bg-ink ring-2 ring-white" style={{ left: `${100 * tick}%` }} />
        ))}
      </div>
      <div className="relative mt-1.5 h-4 text-xs text-soft tabular-nums">
        {ticks.map((tick) => (
          <span key={tick} className="absolute -translate-x-1/2" style={{ left: `${100 * tick}%` }}>
            {number(100 * tick)}
          </span>
        ))}
      </div>
    </div>
  );
}

/** Shows that the explanation is the calculation itself: start + phrases = score. */
function ScoreSum({ analysis }: { analysis: Analysis }) {
  const t = useText();
  const { start, rest, phrases, score } = analysis.spam;
  if (start === null || rest === null) return null;
  const listed = phrases.reduce((sum, p) => sum + p.weight, 0);
  const rows: [string, string][] = [
    [t.result.sumStart, signed(start, 2)],
    [t.result.sumPhrases(phrases.length), signed(listed, 2)],
    [t.result.sumRest, signed(rest, 2)],
    [t.result.sumTotal, signed(start + listed + rest, 2)],
  ];
  return (
    <details className="mt-3 text-sm">
      <summary className="font-semibold text-brand">{t.result.sumTitle}</summary>
      <table className="mt-2 w-full">
        <tbody>
          {rows.map(([name, value], i) => (
            <tr key={name} className={cx(i === rows.length - 1 && "border-t border-line font-semibold")}>
              <th scope="row" className="py-0.5 text-left font-[inherit]">
                {name}
              </th>
              <td className="text-right tabular-nums">{value}</td>
            </tr>
          ))}
        </tbody>
      </table>
      <p className="mt-1 text-soft">{t.result.sumResult(score ?? 0)}</p>
    </details>
  );
}

function ModelScores({ scores, used }: { scores: Analysis["spam"]["scores"]; used: string }) {
  const t = useText();
  const entries = (["nb", "logreg", "svm"] as const).filter((key) => scores[key] !== undefined);
  if (entries.length === 0) return null;
  return (
    <div className="mt-4">
      <h4 className="mb-1 text-sm font-semibold">{t.result.allModels}</h4>
      <dl className="grid grid-cols-3 gap-2">
        {entries.map((key) => (
          <div key={key} className={cx("rounded-lg border px-2 py-1.5", key === used ? "border-brand bg-brand-tint" : "border-line")}>
            <dt className="text-xs text-soft">{t.model[key]}</dt>
            <dd className="font-semibold tabular-nums">{scores[key]}</dd>
          </div>
        ))}
      </dl>
    </div>
  );
}

function WarningSigns({ analysis, onActive }: { analysis: Analysis; onActive: (id: string | null) => void }) {
  const { code, t } = useI18n();
  const { signs, points, warning_from, active } = analysis.warnings;
  return (
    <section aria-label={t.result.warningSigns}>
      <div className="flex items-center justify-between gap-3">
        <h3 className="font-semibold">{t.result.warningSigns}</h3>
        {active && <WarningChip warned />}
      </div>
      {signs.length > 0 && <p className="mb-2 text-sm text-soft">{t.result.points(points, warning_from)}</p>}
      {signs.length === 0 ? (
        <p className="text-soft">{t.result.noSigns}</p>
      ) : (
        <>
          <ul className="space-y-2.5">
            {signs.map((sign) => (
              <li key={sign.id} onMouseEnter={() => onActive(sign.id)} onMouseLeave={() => onActive(null)} className="border-l-2 border-high pl-3">
                <p className="font-semibold">{sign.title[code]}</p>
                {analysis.text !== null && sign.spans.length > 0 && (
                  <p className="text-sm text-high">{sign.spans.map(({ start, end }) => `“${analysis.text?.slice(start, end)}”`).join(", ")}</p>
                )}
                <p className="text-sm text-soft">{sign.reason[code]}</p>
              </li>
            ))}
          </ul>
          {!active && <p className="mt-2 text-sm text-soft">{t.result.belowWarning}</p>}
        </>
      )}
    </section>
  );
}
