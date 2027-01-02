// The message as a chat bubble, with the evidence marked on the exact words.

import type { Analysis } from "../api/client";
import { useText } from "../i18n";
import { cx } from "./ui";

export type Mark = { start: number; end: number; kind: "spam" | "sign" | "other"; id: string };
export type Piece = { text: string; spam: boolean; sign: boolean; ids: string[] };

export const SHOWN_PHRASES = 6;

/** The phrases listed next to the score, and every matched warning sign. */
export function marksOf(analysis: Analysis): Mark[] {
  // In a message with a low score there is nothing to point out, so its phrases only light up on hover.
  const colored = analysis.spam.level !== "low";
  return [
    ...analysis.spam.phrases
      .slice(0, SHOWN_PHRASES)
      .flatMap((phrase) => phrase.spans.map((span) => ({ ...span, kind: colored && phrase.weight > 0 ? ("spam" as const) : ("other" as const), id: phrase.text }))),
    ...analysis.warnings.signs.flatMap((sign) => sign.spans.map((span) => ({ ...span, kind: "sign" as const, id: sign.id }))),
  ];
}

/** Cut the text wherever a mark starts or ends, because marks may overlap. */
export function split(text: string, marks: Mark[]): Piece[] {
  const cuts = [...new Set([0, text.length, ...marks.flatMap((m) => [m.start, m.end])])].sort((a, b) => a - b);
  return cuts.slice(0, -1).map((start, i) => {
    const here = marks.filter((m) => m.start <= start && m.end > start);
    return {
      text: text.slice(start, cuts[i + 1]),
      spam: here.some((m) => m.kind === "spam"),
      sign: here.some((m) => m.kind === "sign"),
      ids: here.map((m) => m.id),
    };
  });
}

export function MessageText({ analysis, active }: { analysis: Analysis; active?: string | null }) {
  const t = useText();
  if (analysis.text === null) return <p className="rounded-lg bg-none-tint px-4 py-3 text-none">{t.result.cleared}</p>;
  const pieces = split(analysis.text, marksOf(analysis));
  return (
    <div>
      <p lang={analysis.language === "vi" ? "vi" : "en"} className="rounded-2xl rounded-bl-sm bg-page px-4 py-3 leading-relaxed wrap-anywhere">
        {pieces.map((piece, i) =>
          piece.ids.length === 0 ? (
            piece.text
          ) : (
            <mark
              key={i}
              className={cx(
                "rounded-xs text-inherit transition-colors",
                piece.spam ? "bg-[#fbd8c3]" : "bg-transparent",
                piece.sign && "underline decoration-high decoration-2 underline-offset-4",
                active && piece.ids.includes(active) && "bg-ink! text-white!",
              )}
            >
              {piece.text}
            </mark>
          ),
        )}
      </p>
      {pieces.some((piece) => piece.spam || piece.sign) && (
        <p className="mt-2 flex flex-wrap gap-x-4 gap-y-1 text-xs text-soft">
          {pieces.some((piece) => piece.spam) && (
            <span>
              <span className="mr-1.5 inline-block h-3 w-4 rounded-xs bg-[#fbd8c3] align-[-2px]" aria-hidden />
              {t.result.legendSpam}
            </span>
          )}
          {pieces.some((piece) => piece.sign) && (
            <span>
              <span className="mr-1.5 inline-block w-4 border-b-2 border-high align-[3px]" aria-hidden />
              {t.result.legendSign}
            </span>
          )}
        </p>
      )}
    </div>
  );
}
