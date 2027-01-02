// How results look everywhere: the spam level, the scam warning and the recommended action.

import { CircleCheck, CircleHelp, CircleMinus, CircleX, type LucideIcon, ShieldAlert } from "lucide-react";
import type { Level, Recommendation } from "../api/client";
import { useText } from "../i18n";
import { cx } from "./ui";

export const LEVEL_STYLE: Record<Level, { chip: string; fill: string; icon: LucideIcon }> = {
  high: { chip: "bg-high-tint text-high", fill: "bg-high", icon: CircleX },
  uncertain: { chip: "bg-unsure-tint text-unsure", fill: "bg-unsure", icon: CircleHelp },
  low: { chip: "bg-low-tint text-low", fill: "bg-low", icon: CircleCheck },
  insufficient: { chip: "bg-none-tint text-none", fill: "bg-none", icon: CircleMinus },
};

const chip = "inline-flex items-center gap-1.5 rounded-md px-2 py-0.5 text-sm font-semibold whitespace-nowrap";

export function LevelChip({ level, score }: { level: Level; score?: number | null }) {
  const t = useText();
  const { chip: color, icon: Icon } = LEVEL_STYLE[level];
  return (
    <span className={cx(chip, color)}>
      <Icon className="size-3.5" aria-hidden />
      {t.level[level]}
      {typeof score === "number" && <span className="tabular-nums">{score}</span>}
    </span>
  );
}

export function WarningChip({ warned }: { warned: boolean }) {
  const t = useText();
  if (!warned) return <span className="text-sm text-soft">{t.result.noWarning}</span>;
  return (
    <span className={cx(chip, "bg-high-tint text-high")}>
      <ShieldAlert className="size-3.5" aria-hidden />
      {t.result.warning}
    </span>
  );
}

/** The recommended action in one or two words, as in the "Action" column. */
export function Action({ id }: { id: Recommendation }) {
  const t = useText();
  return <span className={cx("text-sm", id === "no_action" ? "text-soft" : "font-semibold text-ink")}>{t.action[id]}</span>;
}
