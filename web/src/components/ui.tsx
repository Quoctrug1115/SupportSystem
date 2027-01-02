// Small building blocks shared by every page.

import { ChevronLeft, ChevronRight, CircleAlert, LoaderCircle, type LucideIcon } from "lucide-react";
import { type ComponentProps, createContext, type ReactNode, useCallback, useContext, useEffect, useRef, useState } from "react";
import { ApiError } from "../api/client";
import { useText } from "../i18n";

export const cx = (...names: (string | false | null | undefined)[]) => names.filter(Boolean).join(" ");

// --- Buttons and fields ---

const BUTTON = {
  primary: "bg-brand text-white hover:bg-brand-dark",
  plain: "border border-line bg-white text-brand hover:bg-brand-tint",
  quiet: "text-brand hover:bg-brand-tint",
  danger: "border border-line bg-white text-high hover:bg-high-tint",
};

type ButtonProps = ComponentProps<"button"> & { kind?: keyof typeof BUTTON; small?: boolean; icon?: LucideIcon; busy?: boolean };

export function Button({ kind = "plain", small, icon: Icon, busy, className, children, disabled, ...rest }: ButtonProps) {
  return (
    <button
      type="button"
      disabled={disabled || busy}
      className={cx(
        "inline-flex items-center justify-center gap-2 rounded-lg font-semibold whitespace-nowrap transition-colors disabled:cursor-not-allowed disabled:opacity-50",
        small ? "h-8 px-3 text-sm" : "h-10 px-4",
        BUTTON[kind],
        className,
      )}
      {...rest}
    >
      {busy ? <LoaderCircle className="size-4 animate-spin" aria-hidden /> : Icon && <Icon className="size-4 shrink-0" aria-hidden />}
      {children}
    </button>
  );
}

export const FIELD = "w-full rounded-lg border border-line bg-field px-3 text-ink placeholder:text-soft";

export function Field({ label, hint, children }: { label: string; hint?: ReactNode; children: ReactNode }) {
  return (
    <label className="block">
      <span className="mb-1 block text-sm font-medium text-soft">{label}</span>
      {children}
      {hint && <span className="mt-1 block text-sm text-soft">{hint}</span>}
    </label>
  );
}

type SelectProps<T extends string> = {
  label: string;
  value: T;
  options: readonly (readonly [T, string])[];
  onChange: (value: T) => void;
  hideLabel?: boolean;
  className?: string;
};

export function Select<T extends string>({ label, value, options, onChange, hideLabel, className }: SelectProps<T>) {
  const field = (
    <select
      aria-label={hideLabel ? label : undefined}
      className={cx("h-10 rounded-lg border border-line bg-white px-3 text-ink", hideLabel ? className : "w-full")}
      value={value}
      onChange={(event) => onChange(event.target.value as T)}
    >
      {options.map(([key, name]) => (
        <option key={key} value={key}>
          {name}
        </option>
      ))}
    </select>
  );
  return hideLabel ? field : <Field label={label}>{field}</Field>;
}

type ChoicesProps<T extends string> = Omit<SelectProps<T>, "hideLabel" | "className"> & { twoColumns?: boolean };

/** A few choices where exactly one is active. */
export function Choices<T extends string>({ label, value, options, onChange, twoColumns }: ChoicesProps<T>) {
  return (
    <div role="radiogroup" aria-label={label} className={cx("gap-1 rounded-lg bg-none-tint p-1", twoColumns ? "grid grid-cols-2 text-center" : "flex flex-wrap")}>
      {options.map(([key, name]) => (
        <label
          key={key}
          className={cx(
            "rounded-md px-2 py-1.5 text-sm font-semibold transition-colors sm:px-3 has-focus-visible:outline-2 has-focus-visible:outline-brand",
            key === value ? "bg-white text-brand shadow-[0_0_0_1px_var(--color-line)]" : "text-none hover:text-ink",
          )}
        >
          <input type="radio" className="sr-only" name={label} checked={key === value} onChange={() => onChange(key)} />
          {name}
        </label>
      ))}
    </div>
  );
}

// --- Page structure ---

export function PageTitle({ title, badge, children }: { title: string; badge?: string; children?: ReactNode }) {
  return (
    <header className="mb-5 flex flex-wrap items-center gap-x-4 gap-y-3 border-b border-line pb-4">
      <h1 className="text-2xl font-bold tracking-tight sm:text-[1.75rem]">{title}</h1>
      <div className="ml-auto flex flex-wrap items-center gap-3">
        {children}
        {badge && <span className="rounded-md bg-brand-tint px-3 py-1.5 text-xs font-bold text-brand">{badge}</span>}
      </div>
    </header>
  );
}

export function Card({ title, aside, children, className, ...rest }: Omit<ComponentProps<"section">, "title"> & { title?: string; aside?: ReactNode }) {
  return (
    <section className={cx("rounded-xl border border-line bg-white p-4 sm:p-5", className)} {...rest}>
      {title && (
        <div className="mb-3 flex flex-wrap items-center justify-between gap-2">
          <h2 className="text-lg font-semibold">{title}</h2>
          {aside}
        </div>
      )}
      {children}
    </section>
  );
}

/** Two columns on wide screens: the content, and the selected item next to it. */
export function WithPanel({ children, panel }: { children: ReactNode; panel: ReactNode }) {
  return (
    <div className="grid items-start gap-4 xl:grid-cols-[minmax(0,1fr)_23rem]">
      <div className="min-w-0 space-y-4">{children}</div>
      <div className="min-w-0 xl:sticky xl:top-4">{panel}</div>
    </div>
  );
}

// --- Loading, problems, empty states ---

export function Loading() {
  const t = useText();
  return (
    <p role="status" className="flex items-center gap-2 py-8 text-soft">
      <LoaderCircle className="size-4 animate-spin" aria-hidden /> {t.common.loading}
    </p>
  );
}

export function useProblem() {
  const t = useText();
  return (error: unknown): string => {
    if (!(error instanceof ApiError)) return t.errors.server;
    return (t.errors as Record<string, string>)[error.code] ?? error.message;
  };
}

export function Problem({ error, retry }: { error: unknown; retry?: () => void }) {
  const t = useText();
  const explain = useProblem();
  if (!error) return null;
  return (
    <div role="alert" className="flex flex-wrap items-center gap-3 rounded-lg bg-high-tint px-4 py-3 text-high">
      <CircleAlert className="size-5 shrink-0" aria-hidden />
      <span className="min-w-0 flex-1">{explain(error)}</span>
      {retry && (
        <Button small onClick={retry}>
          {t.common.retry}
        </Button>
      )}
    </div>
  );
}

export const Empty = ({ children }: { children: ReactNode }) => <p className="py-8 text-center text-soft">{children}</p>;

export function Pager({ page, pageSize, total, onPage }: { page: number; pageSize: number; total: number; onPage: (page: number) => void }) {
  const t = useText();
  const last = Math.max(1, Math.ceil(total / pageSize));
  useEffect(() => {
    if (page > last) onPage(last); // the list got shorter: a replay started, or the last item of a page was deleted
  }, [page, last, onPage]);
  if (total <= pageSize) return null;
  return (
    <nav aria-label={t.common.pages} className="mt-3 flex items-center justify-end gap-2 text-sm text-soft">
      <span className="tabular-nums">{t.common.range((page - 1) * pageSize + 1, Math.min(page * pageSize, total), total)}</span>
      <Button small icon={ChevronLeft} aria-label={t.common.previous} disabled={page <= 1} onClick={() => onPage(page - 1)} className="px-2" />
      <Button small icon={ChevronRight} aria-label={t.common.next} disabled={page >= last} onClick={() => onPage(page + 1)} className="px-2" />
    </nav>
  );
}

// --- Dialog and short messages ---

type ConfirmProps = { title: string; text: string; action: string; busy?: boolean; onConfirm: () => void; onClose: () => void };

/** Asks before something is deleted. Escape and Cancel both close it without doing anything. */
export function Confirm({ title, text, action, busy, onConfirm, onClose }: ConfirmProps) {
  const t = useText();
  const dialog = useRef<HTMLDialogElement>(null);
  useEffect(() => dialog.current?.showModal(), []);
  return (
    <dialog ref={dialog} onClose={onClose} aria-labelledby="confirm-title" className="m-auto w-[min(26rem,calc(100vw-2rem))] rounded-xl p-6 text-ink">
      <h2 id="confirm-title" className="text-lg font-semibold">
        {title}
      </h2>
      <p className="mt-2 text-soft">{text}</p>
      <div className="mt-5 flex justify-end gap-2">
        <Button onClick={() => dialog.current?.close()}>{t.common.cancel}</Button>
        <Button kind="danger" busy={busy} onClick={onConfirm}>
          {action}
        </Button>
      </div>
    </dialog>
  );
}

const ToastContext = createContext<(message: ReactNode) => void>(() => {});

export function ToastProvider({ children }: { children: ReactNode }) {
  const [message, setMessage] = useState<ReactNode>(null);
  const timer = useRef(0);
  const show = useCallback((next: ReactNode) => {
    setMessage(next);
    window.clearTimeout(timer.current);
    timer.current = window.setTimeout(() => setMessage(null), 6000);
  }, []);
  return (
    <ToastContext value={show}>
      {children}
      <div role="status" className="pointer-events-none fixed inset-x-0 bottom-5 z-50 flex justify-center px-4">
        {message && <div className="pointer-events-auto rounded-lg bg-ink px-4 py-3 text-white shadow-lg">{message}</div>}
      </div>
    </ToastContext>
  );
}

export const useToast = () => useContext(ToastContext);
