export const percent = (value: number, digits = 1) => `${(100 * value).toFixed(digits)}%`;

export const number = (value: number, digits = 0) =>
  value.toLocaleString("en", { minimumFractionDigits: digits, maximumFractionDigits: digits });

/** "+3", "−2" or "0", with a real minus sign. */
export function signed(value: number, digits = 0): string {
  const shown = number(Math.abs(value), digits);
  if (Number(shown.replaceAll(",", "")) === 0) return shown;
  return (value > 0 ? "+" : "−") + shown;
}

export const dateTime = (iso: string) =>
  new Date(iso).toLocaleString("en-GB", { day: "2-digit", month: "short", hour: "2-digit", minute: "2-digit" });

/** Simulated time since the start of a run: 7385 becomes "2:03:05". */
export function clock(seconds: number): string {
  const two = (n: number) => String(n).padStart(2, "0");
  return `${Math.floor(seconds / 3600)}:${two(Math.floor(seconds / 60) % 60)}:${two(seconds % 60)}`;
}

/** The beginning of a SHA-256 in groups of four, written exactly as in the Android app. */
export const certificateCode = (sha256: string) => sha256.slice(0, 20).match(/.{4}/g)?.join(" ");
