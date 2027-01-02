// A value with its range, drawn on a small scale: the dot is the value, the line is the range.

type Props = { value: number; low: number; high: number; min: number; max: number; strong?: boolean };

export function Interval({ value, low, high, min, max, strong }: Props) {
  const at = (x: number) => `${Math.min(100, Math.max(0, (100 * (x - min)) / (max - min)))}%`;
  const color = strong ? "bg-chart-1" : "bg-none";
  return (
    <span className="relative mt-1 block h-3 w-full min-w-20" aria-hidden>
      <span className="absolute inset-x-0 top-1/2 h-px bg-line" />
      <span className={`absolute top-1/2 h-0.5 -translate-y-1/2 ${color}`} style={{ left: at(low), right: `calc(100% - ${at(high)})` }} />
      <span className={`absolute top-1/2 size-2.5 -translate-1/2 rounded-full ring-2 ring-white ${color}`} style={{ left: at(value) }} />
    </span>
  );
}
