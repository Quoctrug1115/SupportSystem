// Try out settings on a stream of messages: run, compare with another run, repeat with many seeds.

import { useMutation, useQueryClient } from "@tanstack/react-query";
import { Dices, Download, Play, Scale, X } from "lucide-react";
import { type ReactNode, useEffect, useMemo, useRef, useState } from "react";
import { api, type Comparison, download, ok, type Run, type RunItem, type RunSettings, type Spread, type Sweep, type Thresholds } from "../../api/client";
import { useComparison, useRun, useRunItem, useRunItems, useRuns } from "../../api/queries";
import { AnalysisView } from "../../components/AnalysisView";
import { axis, Chart, COLOR, reference, tooltip } from "../../components/Chart";
import { Interval } from "../../components/Interval";
import { Action, LevelChip } from "../../components/results";
import { Button, Card, cx, Empty, FIELD, Field, Loading, Pager, Problem, Select, useProblem, useToast } from "../../components/ui";
import { useText } from "../../i18n";
import { clock, number, signed } from "../../lib/format";
import { useCan } from "../../session";

const SEEDS = 30;

const sameMessages = (a: RunSettings, b: RunSettings) => a.seed === b.seed && a.size === b.size && a.spam_rate === b.spam_rate;

export function Simulation() {
  const t = useText();
  const cache = useQueryClient();
  const canRun = useCan("analyst");
  const runs = useRuns();
  const demo = useRuns("demo").data?.items[0];
  const [chosen, setChosen] = useState<number | null>(null);
  const [otherId, setOtherId] = useState<number | null>(null);
  const id = chosen ?? demo?.id ?? null;
  const run = useRun(id);
  const items = useRunItems(id);
  const [open, setOpen] = useState<number | null>(null);
  const [draft, setDraft] = useState<RunSettings | null>(null);
  const settings = draft ?? run.data?.settings ?? null;

  const start = useMutation({
    mutationFn: (body: RunSettings) => ok(api.POST("/api/v1/runs", { body: { ...body, parent_id: run.data && sameMessages(body, run.data.settings) ? run.data.id : null } })),
    onSuccess: (made) => {
      // A run with the same messages is a what-if: show what changed since the previous run.
      setOtherId(run.data && sameMessages(made.settings, run.data.settings) ? run.data.id : null);
      setChosen(made.id);
      setDraft(null);
      void cache.invalidateQueries({ queryKey: ["runs", "list"] });
    },
  });
  const suggest = useMutation({
    mutationFn: (body: RunSettings) => ok(api.POST("/api/v1/runs/thresholds", { body: { model: body.model, costs: body.costs } })),
    onSuccess: ({ suggested }) => settings && setDraft({ ...settings, low: suggested.low, high: suggested.high }),
  });
  const list = [...(demo ? [demo] : []), ...(runs.data?.items ?? []).filter((r) => r.id !== demo?.id)];
  const name = (r: Run) => (r.owner === null ? `${r.code}, ${t.sim.demoRun}` : `${r.code}, ${t.sim.by(r.owner)}`);

  if (run.error) return <Problem error={run.error} retry={() => void run.refetch()} />;
  if (!run.data || !settings) return <Loading />;
  const comparable = list.filter((r) => r.id !== run.data.id && sameMessages(r.settings, run.data.settings));
  return (
    <div className="grid items-start gap-4 xl:grid-cols-[19rem_minmax(0,1fr)]">
      <Card title={t.sim.settings} className="xl:sticky xl:top-4">
        {!canRun && <p className="mb-3 rounded-lg bg-none-tint px-3 py-2 text-sm text-none">{t.sim.needsAnalyst}</p>}
        <SettingsForm
          value={settings}
          disabled={!canRun}
          onChange={setDraft}
          onSuggest={() => suggest.mutate(settings)}
          suggesting={suggest.isPending}
          onRun={() => start.mutate(settings)}
          running={start.isPending}
          changed={draft !== null}
        />
        <div className="mt-3">
          <Problem error={start.error ?? suggest.error} />
        </div>
      </Card>

      <div className="min-w-0 space-y-4">
        <div className="flex flex-wrap items-end gap-3">
          <div className="w-full sm:w-72">
            <Select
              label={t.sim.showRun}
              value={String(run.data.id)}
              options={list.map((r) => [String(r.id), name(r)] as const)}
              onChange={(next) => {
                setChosen(Number(next));
                setOtherId(null);
                setDraft(null);
              }}
            />
          </div>
          <div className="w-full sm:w-72">
            <Select label={t.sim.compareWith} value={String(otherId ?? "")} options={[["", comparable.length ? t.sim.nothing : t.sim.noOther], ...comparable.map((r) => [String(r.id), name(r)] as const)]} onChange={(next) => setOtherId(next ? Number(next) : null)} />
          </div>
        </div>
        <Summary run={run.data} />
        {otherId !== null && <Compare a={otherId} b={run.data.id} onOpen={setOpen} />}
        {items.data && (
          <Card title={t.sim.streamTitle}>
            <p className="mb-3 max-w-[75ch] text-soft">{t.sim.streamText}</p>
            <Stream items={items.data.items} settings={run.data.settings} onOpen={setOpen} />
          </Card>
        )}
        {suggest.data && <CostCurve result={suggest.data} current={settings} onUse={(low, high) => setDraft({ ...settings, low, high })} />}
        {canRun && <Repeat settings={run.data.settings} other={list.find((r) => r.id === otherId)?.settings} names={[run.data.code, list.find((r) => r.id === otherId)?.code ?? ""]} />}
      </div>
      {open !== null && <Details runId={run.data.id} position={open} onClose={() => setOpen(null)} />}
    </div>
  );
}

// --- Settings ---

type FormProps = {
  value: RunSettings;
  disabled: boolean;
  changed: boolean;
  onChange: (value: RunSettings) => void;
  onSuggest: () => void;
  suggesting: boolean;
  onRun: () => void;
  running: boolean;
};

function SettingsForm({ value, disabled, changed, onChange, onSuggest, suggesting, onRun, running }: FormProps) {
  const t = useText();
  const set = (next: Partial<RunSettings>) => onChange({ ...value, ...next });
  const input = `${FIELD} h-10 tabular-nums`;
  const amount = (key: keyof RunSettings["costs"], label: string) => (
    <Field label={label}>
      <input type="number" min={0.1} max={1000} step="any" required className={input} value={value.costs[key] || ""} onChange={(e) => set({ costs: { ...value.costs, [key]: e.target.valueAsNumber || 0 } })} />
    </Field>
  );
  return (
    <form
      onSubmit={(e) => {
        e.preventDefault();
        onRun();
      }}
    >
      <fieldset disabled={disabled} className="space-y-4">
        <div>
          <h3 className="mb-2 text-sm font-semibold">{t.sim.messages}</h3>
          <div className="grid grid-cols-3 gap-2">
            <Field label={t.sim.size}>
              <input type="number" min={10} max={1000} required className={input} value={value.size || ""} onChange={(e) => set({ size: e.target.valueAsNumber || 0 })} />
            </Field>
            <Field label={t.sim.spamShare}>
              <input type="number" min={0} max={100} required className={input} value={Math.round(100 * value.spam_rate)} onChange={(e) => set({ spam_rate: (e.target.valueAsNumber || 0) / 100 })} />
            </Field>
            <Field label={t.sim.seed}>
              <input type="number" min={0} max={999999} required className={input} value={value.seed} onChange={(e) => set({ seed: e.target.valueAsNumber || 0 })} />
            </Field>
          </div>
          <p className="mt-1 text-sm text-soft">{t.sim.seedHelp}</p>
        </div>
        <Select label={t.lab.model} value={value.model} options={(["nb", "logreg", "svm"] as const).map((k) => [k, t.model[k]] as const)} onChange={(model) => set({ model })} />
        <div>
          <h3 className="mb-1 text-sm font-semibold">{t.sim.thresholds}</h3>
          <Slider label={t.sim.lowUpTo} value={value.low} onChange={(low) => set({ low, high: Math.max(low, value.high) })} />
          <Slider label={t.sim.highFrom} value={value.high} onChange={(high) => set({ high, low: Math.min(high, value.low) })} />
        </div>
        <div>
          <h3 className="mb-2 text-sm font-semibold">{t.sim.costs}</h3>
          <div className="grid grid-cols-3 items-end gap-2">
            {amount("missed_spam", t.sim.costMissed)}
            {amount("false_alarm", t.sim.costAlarm)}
            {amount("manual_review", t.sim.costReview)}
          </div>
          <Button small icon={Scale} busy={suggesting} onClick={onSuggest} className="mt-2 w-full">
            {t.sim.suggest}
          </Button>
        </div>
        <Button type="submit" kind="primary" icon={Play} busy={running} className="w-full">
          {t.sim.run}
        </Button>
        {changed && <p className="text-center text-sm text-soft">{t.sim.notRunYet}</p>}
      </fieldset>
    </form>
  );
}

function Slider({ label, value, onChange }: { label: string; value: number; onChange: (value: number) => void }) {
  return (
    <label className="mt-1 block">
      <span className="flex justify-between text-sm text-soft">
        {label}
        <span className="font-semibold text-ink tabular-nums">{number(100 * value)}</span>
      </span>
      <input type="range" min={0} max={100} step={1} className="w-full accent-brand" value={Math.round(100 * value)} onChange={(e) => onChange(e.target.valueAsNumber / 100)} />
    </label>
  );
}

// --- Result of one run ---

function Summary({ run }: { run: Run }) {
  const t = useText();
  const toast = useToast();
  const explain = useProblem();
  const s = run.summary;
  const tiles: [string, string, string, boolean?][] = [
    [t.sim.caught, `${s.spam_caught} / ${s.spam}`, t.sim.caughtNote],
    [t.sim.missed, String(s.missed_spam), t.sim.missedNote, s.missed_spam > 0],
    [t.sim.alarms, String(s.false_alarms), t.sim.alarmsNote, s.false_alarms > 0],
    [t.sim.review, String(s.needs_review), t.sim.reviewNote],
    [t.sim.cost, number(s.cost_per_message, 3), t.sim.costNote],
  ];
  return (
    <Card
      title={run.code}
      aside={
        <Button small icon={Download} onClick={() => download(`/api/v1/runs/${run.id}/export.csv`).catch((error) => toast(explain(error)))}>
          {t.common.export}
        </Button>
      }
    >
      <dl className="grid grid-cols-2 gap-x-4 gap-y-3 md:grid-cols-5">
        {tiles.map(([label, value, note, bad]) => (
          <div key={label}>
            <dt className="text-sm text-soft">{label}</dt>
            <dd className={cx("text-2xl font-bold", bad && "text-high")}>{value}</dd>
            <dd className="text-xs text-soft">{note}</dd>
          </div>
        ))}
      </dl>
      <p className="mt-4 border-t border-line pt-3 text-sm text-soft">
        {t.sim.facts(t.model[run.settings.model], number(100 * run.settings.low), number(100 * run.settings.high), run.settings.seed, run.versions.model_version, run.versions.ruleset_version)}{" "}
        {t.sim.fingerprint(run.fingerprint)} {run.same_result_as && <strong className="font-semibold text-low">{t.sim.sameResult(run.same_result_as)}</strong>}
      </p>
      <Note run={run} />
    </Card>
  );
}

function Note({ run }: { run: Run }) {
  const t = useText();
  const cache = useQueryClient();
  const toast = useToast();
  const [note, setNote] = useState(run.note ?? "");
  useEffect(() => setNote(run.note ?? ""), [run.id, run.note]);
  const save = useMutation({
    mutationFn: () => ok(api.PATCH("/api/v1/runs/{run_id}", { params: { path: { run_id: run.id } }, body: { note } })),
    onSuccess: (saved) => {
      cache.setQueryData(["runs", run.id], saved);
      toast(t.sim.noteSaved(run.code));
    },
  });
  if (!run.mine) return run.note ? <p className="mt-2 text-sm">{run.note}</p> : null;
  return (
    <div className="mt-3">
      <div className="flex gap-2">
        <input aria-label={t.sim.note} placeholder={t.sim.notePlaceholder} className={`${FIELD} h-10`} maxLength={500} value={note} onChange={(e) => setNote(e.target.value)} />
        <Button busy={save.isPending} disabled={note === (run.note ?? "")} onClick={() => save.mutate()}>
          {t.sim.saveNote}
        </Button>
      </div>
      <Problem error={save.error} />
    </div>
  );
}

// --- Every message as a dot ---

type Dot = { value: [number, number]; item: RunItem };

function Stream({ items, settings, onOpen }: { items: RunItem[]; settings: RunSettings; onOpen: (position: number) => void }) {
  const t = useText();
  const option = useMemo(() => {
    const dots = (label: RunItem["label"]): Dot[] => items.filter((i) => i.label === label).map((item) => ({ value: [item.at_seconds / 3600, item.score ?? -9], item }));
    const look = (color: string) => ({ type: "scatter", symbolSize: 10, cursor: "pointer", itemStyle: { color, borderColor: "#fff", borderWidth: 1.5, opacity: 1 } });
    return {
      grid: { left: 52, right: 74, top: 12, bottom: 44 },
      xAxis: axis(t.sim.hours, { type: "value", min: 0, nameGap: 28, splitLine: { show: false } }),
      yAxis: axis(t.result.spamScore, { type: "value", min: -16, max: 100, interval: 20, nameGap: 36, axisLabel: { formatter: (v: number) => (v < 0 ? "" : String(v)), color: COLOR.soft, customValues: [0, 20, 40, 60, 80, 100] }, axisTick: { show: false }, splitLine: { show: false } }),
      tooltip: {
        trigger: "item",
        formatter: ({ data }: { data: Dot }) =>
          tooltip(
            data.item.msg_id,
            [
              { name: t.result.spamScore, value: data.item.score === null ? t.level.insufficient : String(data.item.score) },
              { name: t.sim.uciLabel, value: t.label[data.item.label] },
              { name: t.sim.arrived, value: clock(data.item.at_seconds) },
            ],
            data.item.text.length > 140 ? `${data.item.text.slice(0, 140)}…` : data.item.text,
          ),
      },
      series: [
        {
          ...look(COLOR.one),
          data: dots("ham"),
          markLine: reference([
            { at: 100 * settings.high, name: t.sim.lineHigh(number(100 * settings.high)), along: "yAxis" as const },
            ...(settings.low < settings.high ? [{ at: 100 * settings.low, name: t.sim.lineLow(number(100 * settings.low)), along: "yAxis" as const }] : []),
          ]),
          markArea: { silent: true, itemStyle: { color: "#e8edf5" }, label: { show: false }, data: [[{ yAxis: -16 }, { yAxis: -3 }]] },
        },
        { ...look(COLOR.two), data: dots("spam"), z: 3 },
      ],
    };
  }, [items, settings, t]);
  return (
    <>
      <Chart
        label={t.sim.streamTitle}
        height={320}
        option={option}
        onPoint={(data) => onOpen((data as Dot).item.position)}
        legend={[
          { color: COLOR.one, name: t.sim.dotHam, dot: true },
          { color: COLOR.two, name: t.sim.dotSpam, dot: true },
        ]}
        table={{
          head: [t.sim.arrived, t.scan.colMessage, t.sim.uciLabel, t.result.spamScore, t.scan.colRisk],
          rows: items.map((i) => [clock(i.at_seconds), i.msg_id, t.label[i.label], i.score ?? "—", t.level[i.level]]),
        }}
      />
      <p className="text-xs text-soft">{t.sim.greyStrip}</p>
    </>
  );
}

// --- Compare two runs ---

const MEASURES = [
  ["spam_caught", 0, 1],
  ["missed_spam", 0, -1],
  ["false_alarms", 0, -1],
  ["needs_review", 0, -1],
  ["scam_warnings", 0, 0],
  ["cost_per_message", 3, -1],
] as const;
const CHANGED_ROWS = 6;

function Compare({ a, b, onOpen }: { a: number; b: number; onOpen: (position: number) => void }) {
  const t = useText();
  const result = useComparison(a, b);
  const [page, setPage] = useState(1);
  useEffect(() => setPage(1), [a, b]);
  if (result.error) return <Problem error={result.error} />;
  if (!result.data) return <Loading />;
  const data: Comparison = result.data;
  return (
    <Card title={t.sim.compareTitle(data.a.code, data.b.code)}>
      <div className="grid gap-6 2xl:grid-cols-[minmax(0,23rem)_minmax(0,1fr)]">
        <table className="w-full self-start">
          <thead className="bg-page text-right text-sm text-soft">
            <tr>
              <td className="rounded-l-lg px-3 py-2" />
              <th className="px-2 font-semibold whitespace-nowrap">{data.a.code}</th>
              <th className="px-2 font-semibold whitespace-nowrap">{data.b.code}</th>
              <th className="rounded-r-lg px-3 py-2 font-semibold">{t.sim.change}</th>
            </tr>
          </thead>
          <tbody className="text-right tabular-nums">
            {MEASURES.map(([key, digits, better]) => {
              // Costs need the same cost settings on both sides, so they come from the comparison itself.
              const [before, after] = key === "cost_per_message" ? [data.cost_a, data.cost_b] : [data.a.summary[key], data.b.summary[key]];
              const change = after - before;
              const good = change * better;
              return (
                <tr key={key} className="border-b border-line">
                  <th scope="row" className="px-3 py-2 text-left text-sm font-medium">{t.sim.measure[key]}</th>
                  <td className="px-2">{number(before, digits)}</td>
                  <td className="px-2">{number(after, digits)}</td>
                  <td className={cx("px-3 font-semibold", good > 0 && "text-low", good < 0 && "text-high")}>{signed(change, digits)}</td>
                </tr>
              );
            })}
            <tr className="text-sm text-soft">
              <th scope="row" className="px-3 py-2 text-left font-medium">{t.sim.thresholds}</th>
              {[data.a, data.b].map((r, i) => (
                <td key={i} className="px-2">{number(100 * r.settings.low)}–{number(100 * r.settings.high)}</td>
              ))}
              <td />
            </tr>
            <tr className="text-sm text-soft">
              <th scope="row" className="px-3 pb-2 text-left font-medium">{t.lab.model}</th>
              {[data.a, data.b].map((r, i) => (
                <td key={i} className="px-2 pb-2">{t.modelShort[r.settings.model]}</td>
              ))}
              <td />
            </tr>
            <tr className="text-sm text-soft">
              <th scope="row" className="px-3 pb-2 text-left font-medium">{t.sim.rules}</th>
              {[data.a, data.b].map((r, i) => (
                <td key={i} className="px-2 pb-2">{r.versions.ruleset_version}</td>
              ))}
              <td />
            </tr>
          </tbody>
        </table>
        <div className="min-w-0">
          <h3 className="mb-2 font-semibold">{t.sim.changedTitle(data.differences.length)}</h3>
          {data.differences.length === 0 ? (
            <Empty>{t.sim.nothingChanged}</Empty>
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full min-w-[26rem]">
                <tbody>
                  {data.differences.slice((page - 1) * CHANGED_ROWS, page * CHANGED_ROWS).map((d) => (
                    <tr key={d.position} onClick={() => onOpen(d.position)} className="cursor-pointer border-b border-line hover:bg-page">
                      <td className="w-full max-w-0 py-2 pr-3">
                        <button type="button" className="block w-full text-left">
                          <span className="font-semibold">{d.msg_id}</span> <span className="text-sm text-soft">{t.sim.labelled(t.label[d.label])}</span>
                          <span className="block truncate text-sm text-soft">{d.text}</span>
                        </button>
                      </td>
                      <td className="pr-3 whitespace-nowrap">
                        <LevelChip level={d.a.level} score={d.a.score} />
                        <span className="block text-right text-xs"><Action id={d.a.recommendation} /></span>
                      </td>
                      <td className="whitespace-nowrap">
                        <LevelChip level={d.b.level} score={d.b.score} />
                        <span className="block text-right text-xs"><Action id={d.b.recommendation} /></span>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
          <Pager page={page} pageSize={CHANGED_ROWS} total={data.differences.length} onPage={setPage} />
        </div>
      </div>
    </Card>
  );
}

// --- Cost of thresholds ---

type CostProps = { result: Thresholds; current: RunSettings; onUse: (low: number, high: number) => void };

function CostCurve({ result, current, onUse }: CostProps) {
  const t = useText();
  const option = useMemo(
    () => ({
      grid: { left: 56, right: 16, top: 26, bottom: 44 },
      xAxis: axis(t.lab.threshold, { type: "value", min: 0, max: 100, nameGap: 28, splitLine: { show: false } }),
      yAxis: axis(t.sim.costAxis, { type: "value", min: 0, nameGap: 42 }),
      tooltip: {
        trigger: "axis",
        formatter: ([first]: { dataIndex: number }[]) => {
          const p = result.curve[first?.dataIndex ?? 0];
          if (!p) return "";
          return tooltip(t.lab.atThreshold(number(100 * p.threshold)), [{ color: COLOR.one, name: t.sim.movesLow, value: p.low.toFixed(3) }, { color: COLOR.two, name: t.sim.movesHigh, value: p.high.toFixed(3) }]);
        },
      },
      series: (["low", "high"] as const).map((key, i) => {
        const color = i === 0 ? COLOR.one : COLOR.two;
        return {
          type: "line",
          data: result.curve.map((p) => [100 * p.threshold, p[key]]),
          showSymbol: false,
          symbolSize: 8,
          lineStyle: { width: 2, color },
          itemStyle: { color },
          markLine: i === 0 ? reference([...new Set([result.suggested.low, result.suggested.high])].map((at) => ({ at: 100 * at, name: number(100 * at), along: "xAxis" as const }))) : undefined,
        };
      }),
    }),
    [result, t],
  );
  const rows = [
    [t.sim.optionSuggested, result.suggested],
    [t.sim.optionCheapest, result.cheapest],
    [t.sim.optionDefault, result.default],
    [t.sim.optionNoRange, result.no_range],
  ] as const;
  return (
    <Card title={t.sim.costTitle}>
      <p className="mb-3 max-w-[75ch] text-soft">{t.sim.costText(number(100 * result.suggested.low), number(100 * result.suggested.high), number(result.messages))}</p>
      <div className="grid gap-6 2xl:grid-cols-[minmax(0,1fr)_minmax(0,1.1fr)]">
        <Chart
          label={t.sim.costTitle}
          option={option}
          legend={[
            { color: COLOR.one, name: t.sim.movesLow },
            { color: COLOR.two, name: t.sim.movesHigh },
          ]}
          table={{ head: [t.lab.threshold, t.sim.movesLow, t.sim.movesHigh], rows: result.curve.map((p) => [number(100 * p.threshold), p.low.toFixed(3), p.high.toFixed(3)]) }}
        />
        <div className="overflow-x-auto">
          <table className="w-full text-right tabular-nums">
            <thead className="bg-page text-sm text-soft">
              <tr>
                <th className="rounded-l-lg px-3 py-2 text-left font-semibold">{t.sim.thresholds}</th>
                <th className="px-2 font-semibold">{t.sim.missed}</th>
                <th className="px-2 font-semibold">{t.sim.alarms}</th>
                <th className="px-2 font-semibold">{t.sim.review}</th>
                <th className="px-2 font-semibold">{t.sim.cost}</th>
                <td className="rounded-r-lg" />
              </tr>
            </thead>
            <tbody>
              {rows.map(([label, p]) => (
                <tr key={label} className="border-b border-line">
                  <th scope="row" className="px-3 py-2.5 text-left font-[inherit]">
                    {label}
                    <span className="block text-sm font-normal text-soft">{number(100 * p.low)}–{number(100 * p.high)}</span>
                  </th>
                  <td className="px-2">{p.missed_spam}</td>
                  <td className="px-2">{p.false_alarms}</td>
                  <td className="px-2">{p.needs_review}</td>
                  <td className="px-2 font-semibold">{p.cost_per_message.toFixed(3)}</td>
                  <td className="pl-1">
                    <Button small kind="quiet" className="px-2" disabled={p.low === current.low && p.high === current.high} onClick={() => onUse(p.low, p.high)} aria-label={t.sim.useThese(label)}>
                      {t.sim.use}
                    </Button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
          <p className="mt-2 text-sm text-soft">{t.sim.costNoteLong} {t.sim.withoutScore(result.without_score, number(result.messages))}</p>
        </div>
      </div>
    </Card>
  );
}

// --- Many seeds ---

const SWEEP = ["missed_spam", "false_alarms", "needs_review", "scam_warnings", "cost_per_message"] as const;

function Repeat({ settings, other, names }: { settings: RunSettings; other?: RunSettings; names: [string, string] }) {
  const t = useText();
  const sweep = useMutation({
    mutationFn: (): Promise<Sweep> => ok(api.POST("/api/v1/runs/sweep", { body: { a: settings, b: other ?? null, seeds: SEEDS } })),
  });
  const { reset } = sweep;
  useEffect(() => reset(), [settings, other, reset]); // old numbers must not stand next to new settings
  type Side = [string, Record<string, Spread>];
  const sides: Side[] = sweep.data ? [...(sweep.data.b ? [[names[1], sweep.data.b] as Side] : []), [names[0], sweep.data.a]] : [];
  return (
    <Card
      title={t.sim.repeatTitle}
      aside={
        <Button icon={Dices} busy={sweep.isPending} onClick={() => sweep.mutate()}>
          {t.sim.repeat(SEEDS)}
        </Button>
      }
    >
      <p className="max-w-[75ch] text-soft">{other ? t.sim.repeatTextBoth(names[1], names[0]) : t.sim.repeatText}</p>
      <Problem error={sweep.error} />
      {sweep.data && (
        <div className="mt-4 overflow-x-auto">
          <table className="w-full min-w-[36rem]">
            <thead className="bg-page text-left text-sm text-soft">
              <tr>
                <th className="rounded-l-lg px-3 py-2 font-semibold">{t.sim.perRun}</th>
                {sides.map(([name]) => (
                  <th key={name} className="px-3 font-semibold last:rounded-r-lg">{name}</th>
                ))}
              </tr>
            </thead>
            <tbody>
              {SWEEP.map((key) => {
                const digits = key === "cost_per_message" ? 3 : 1;
                const max = Math.max(...sides.map(([, s]) => s[key]?.max ?? 0), key === "cost_per_message" ? 0.01 : 1);
                return (
                  <tr key={key} className="border-b border-line">
                    <th scope="row" className="px-3 py-2.5 text-left font-medium whitespace-nowrap">{t.sim.measure[key]}</th>
                    {sides.map(([name, s]) => {
                      const spread = s[key];
                      if (!spread) return <td key={name} />;
                      return (
                        <td key={name} className="w-2/5 px-3 py-2">
                          <span className="font-semibold tabular-nums">{number(spread.mean, digits)}</span>{" "}
                          <span className="text-sm text-soft tabular-nums">{t.sim.fromTo(number(spread.min, digits === 1 ? 0 : digits), number(spread.max, digits === 1 ? 0 : digits))}</span>
                          <Interval value={spread.mean} low={spread.min} high={spread.max} min={0} max={max} strong />
                        </td>
                      );
                    })}
                  </tr>
                );
              })}
            </tbody>
          </table>
          <p className="mt-2 text-sm text-soft">{t.sim.repeatHelp}</p>
        </div>
      )}
    </Card>
  );
}

// --- One message in a side panel ---

function Details({ runId, position, onClose }: { runId: number; position: number; onClose: () => void }): ReactNode {
  const t = useText();
  const item = useRunItem(runId, position);
  const dialog = useRef<HTMLDialogElement>(null);
  useEffect(() => dialog.current?.showModal(), []);
  return (
    <dialog
      ref={dialog}
      onClose={onClose}
      onClick={(e) => e.target === dialog.current && dialog.current?.close()}
      aria-label={t.scan.selected}
      className="mr-0 ml-auto h-dvh max-h-none w-[min(27rem,100vw)] max-w-none text-ink"
    >
      <div className="min-h-full p-5">
        <div className="mb-3 flex items-start justify-between">
          <div>
            <h2 className="text-xl font-bold">{item.data?.msg_id}</h2>
            <p className="text-sm text-soft">{item.data && t.scan.uciLabel(t.label[item.data.label])}</p>
          </div>
          <Button small kind="quiet" icon={X} aria-label={t.common.close} onClick={() => dialog.current?.close()} />
        </div>
        <Problem error={item.error} />
        {item.data ? <AnalysisView analysis={item.data.analysis} /> : <Loading />}
      </div>
    </dialog>
  );
}
