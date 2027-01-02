// The start page: a demo session with its numbers and history, a box to check any message, and the
// details of the selected one.

import { useMutation, useQueryClient } from "@tanstack/react-query";
import { Download, Pause, Play, RotateCcw } from "lucide-react";
import { type ReactNode, useEffect, useMemo, useRef, useState } from "react";
import { Link } from "react-router";
import { type Analysis, api, download, type Level, ok, type Run, type RunItem } from "../api/client";
import { useRunItem, useRunItems, useRuns, useSamples } from "../api/queries";
import { AnalysisView } from "../components/AnalysisView";
import { Action, LevelChip, WarningChip } from "../components/results";
import { SaveCase, type Source } from "../components/SaveCase";
import { Button, Card, Confirm, cx, Empty, FIELD, Loading, PageTitle, Pager, Problem, Select, useProblem, useToast, WithPanel } from "../components/ui";
import { useText } from "../i18n";
import { clock } from "../lib/format";

const MAX_LENGTH = 2000;
const ROWS = 8;
const REPLAY_STEPS = 120;
const REPLAY_STEP_MS = 100;

type Filter = { level: Level | "all" | "review"; warned: "all" | "yes" };
const NO_FILTER: Filter = { level: "all", warned: "all" };
type Checked = { analysis: Analysis; source: Source; title: string; tag: string };

/** Lets the messages of a run arrive one after another. */
function useReplay(total: number) {
  const [shown, setShown] = useState(total);
  const [playing, setPlaying] = useState(false);
  useEffect(() => {
    setShown(total);
    setPlaying(false);
  }, [total]);
  useEffect(() => {
    if (!playing) return;
    const step = Math.max(1, Math.round(total / REPLAY_STEPS));
    const timer = setInterval(() => setShown((n) => Math.min(n + step, total)), REPLAY_STEP_MS);
    return () => clearInterval(timer);
  }, [playing, total]);
  useEffect(() => {
    if (shown >= total) setPlaying(false);
  }, [shown, total]);
  return {
    shown,
    playing,
    toggle() {
      if (!playing && shown >= total) setShown(0);
      setPlaying(!playing);
    },
  };
}

export function Scan() {
  const t = useText();
  const toast = useToast();
  const explain = useProblem();
  const cache = useQueryClient();
  const panel = useRef<HTMLDivElement>(null);

  const runs = useRuns();
  const demo = useRuns("demo").data?.items[0];
  const [chosenRun, setChosenRun] = useState<number | null>(null);
  const runId = chosenRun ?? demo?.id ?? null;
  const items = useRunItems(runId);
  const all = useMemo(() => items.data?.items ?? [], [items.data]);
  const replay = useReplay(all.length);
  const arrived = all.slice(0, replay.shown);

  const [filter, setFilter] = useState(NO_FILTER);
  const [position, setPosition] = useState<number | null>(null);
  const [checked, setChecked] = useState<Checked | null>(null);
  const [confirming, setConfirming] = useState(false);
  const preselected = useMemo(() => all.findLast((i) => i.warned)?.position ?? all.at(-1)?.position ?? null, [all]);

  const reset = useMutation({
    mutationFn: () => ok(api.POST("/api/v1/reset")),
    onSuccess: async (deleted) => {
      setChosenRun(null);
      setChecked(null);
      setPosition(null);
      setFilter(NO_FILTER);
      setConfirming(false);
      await cache.invalidateQueries();
      toast(t.scan.resetDone(deleted.cases, deleted.runs));
    },
  });

  const showPanel = () => {
    // On small screens the details are below the list.
    if (window.matchMedia("(width < 80rem)").matches) panel.current?.scrollIntoView({ behavior: "smooth", block: "start" });
  };
  const sessionName = (r: Run) => {
    if (r.owner !== null) return t.scan.runSession(r.code, r.settings.seed, r.owner);
    // A database from before the newest rules has an older demo session as well.
    return r.id === demo?.id ? t.scan.demoSession(r.summary.messages) : t.scan.oldDemoSession(r.code, r.versions.ruleset_version);
  };
  const sessions = [...(demo ? [demo] : []), ...(runs.data?.items ?? []).filter((r) => r.id !== demo?.id)];

  return (
    <>
      <PageTitle title={t.scan.title} badge={t.scan.badge} />
      <div className="mb-4 flex flex-wrap items-center gap-2">
        <Select
          label={t.scan.session}
          hideLabel
          className="max-w-full"
          value={String(runId ?? "")}
          options={sessions.map((r) => [String(r.id), sessionName(r)] as const)}
          onChange={(id) => {
            setChosenRun(Number(id));
            setPosition(null);
            setChecked(null);
          }}
        />
        <Button icon={RotateCcw} onClick={() => setConfirming(true)}>
          {t.scan.reset}
        </Button>
        <Button kind="primary" icon={replay.playing ? Pause : Play} onClick={replay.toggle} disabled={all.length === 0} className="sm:ml-auto">
          {replay.playing ? t.scan.pause : replay.shown < all.length ? t.scan.resume : t.scan.start}
        </Button>
      </div>
      {replay.shown < all.length && (
        <div className="mb-4 flex items-center gap-3 text-sm text-soft">
          <progress className="h-1.5 flex-1 overflow-hidden rounded-full accent-brand" value={replay.shown} max={all.length} aria-label={t.scan.progress} />
          <span className="tabular-nums">{t.scan.arrived(replay.shown, all.length, clock(arrived.at(-1)?.at_seconds ?? 0))}</span>
        </div>
      )}
      <Problem error={items.error ?? runs.error} retry={() => void cache.invalidateQueries({ queryKey: ["runs"] })} />
      <Numbers items={arrived} filter={filter} onFilter={setFilter} />

      <WithPanel
        panel={
          <div ref={panel} className="scroll-mt-4">
            {checked ? (
              <Selected title={checked.title} tag={checked.tag} analysis={checked.analysis} source={checked.source} onClear={() => setChecked(null)} />
            ) : (
              <SelectedItem runId={runId} position={position ?? preselected} />
            )}
          </div>
        }
      >
        <CheckMessage
          onChecked={(result) => {
            setChecked(result);
            showPanel();
          }}
          onCleared={() => setChecked(null)}
        />
        <History
          key={runId}
          items={arrived}
          loading={items.isPending && !items.error}
          filter={filter}
          onFilter={setFilter}
          selected={checked ? null : (position ?? preselected)}
          onSelect={(next) => {
            setPosition(next);
            setChecked(null);
            showPanel();
          }}
          onExport={() => runId !== null && download(`/api/v1/runs/${runId}/export.csv`).catch((error) => toast(explain(error)))}
        />
      </WithPanel>

      {confirming && (
        <Confirm title={t.scan.resetTitle} text={t.scan.resetText} action={t.scan.resetAction} busy={reset.isPending} onConfirm={() => reset.mutate()} onClose={() => setConfirming(false)} />
      )}
    </>
  );
}

// --- Numbers ---

function Numbers({ items, filter, onFilter }: { items: RunItem[]; filter: Filter; onFilter: (filter: Filter) => void }) {
  const t = useText();
  const count = (test: (item: RunItem) => boolean) => items.filter(test).length;
  const tiles: { label: string; note: string; value: number; filter: Filter; dot: string }[] = [
    { label: t.scan.messages, note: t.scan.messagesNote, value: items.length, filter: NO_FILTER, dot: "bg-brand" },
    { label: t.scan.spamSignals, note: t.scan.spamSignalsNote, value: count((i) => i.level === "high"), filter: { level: "high", warned: "all" }, dot: "bg-high" },
    { label: t.scan.needsReview, note: t.scan.needsReviewNote, value: count(needsReview), filter: { level: "review", warned: "all" }, dot: "bg-unsure" },
    { label: t.scan.scamWarnings, note: t.scan.scamWarningsNote, value: count((i) => i.warned), filter: { level: "all", warned: "yes" }, dot: "bg-high" },
  ];
  return (
    <div className="mb-4 grid grid-cols-2 gap-3 lg:grid-cols-4">
      {tiles.map((tile) => {
        const active = tile.filter.level === filter.level && tile.filter.warned === filter.warned;
        return (
          <button
            key={tile.label}
            type="button"
            aria-pressed={active}
            onClick={() => onFilter(tile.filter)}
            className={cx("rounded-xl border bg-white px-4 py-3 text-left transition-colors", active ? "border-brand" : "border-line hover:border-brand/50")}
          >
            <span className="flex items-center justify-between gap-2 text-sm font-medium text-soft">
              {tile.label}
              <span className={cx("size-2.5 shrink-0 rounded-full", tile.dot)} aria-hidden />
            </span>
            <span className="block text-3xl leading-tight font-bold">{tile.value}</span>
            <span className="block text-xs text-soft">{tile.note}</span>
          </button>
        );
      })}
    </div>
  );
}

const needsReview = (item: RunItem) => item.level === "uncertain" || item.level === "insufficient";

// --- Check any message ---

function CheckMessage({ onChecked, onCleared }: { onChecked: (result: Checked) => void; onCleared: () => void }) {
  const t = useText();
  const samples = useSamples();
  const [text, setText] = useState("");
  const [sampleId, setSampleId] = useState<string | null>(null);
  const sample = samples.data?.find((s) => s.id === sampleId);

  const analyze = useMutation({
    mutationFn: () => ok(api.POST("/api/v1/analyze", { body: sampleId ? { sample_id: sampleId } : { text } })),
    onSuccess: (analysis) =>
      onChecked({
        analysis,
        source: sampleId ? { sample_id: sampleId } : { text },
        title: sample ? sample.title : t.scan.yourMessage,
        tag: sample ? t.source[sample.source] : t.scan.notSaved,
      }),
  });
  const clear = () => {
    setText("");
    setSampleId(null);
    analyze.reset();
    onCleared();
  };

  return (
    <Card title={t.scan.sampleMessage}>
      <div className="mb-3 flex flex-wrap gap-2">
        {samples.data
          ?.filter((s) => s.scenario)
          .map((s) => (
            <button
              key={s.id}
              type="button"
              aria-pressed={s.id === sampleId}
              onClick={() => {
                setSampleId(s.id);
                setText(s.text);
              }}
              className={cx("rounded-full border px-3 py-1 text-sm transition-colors", s.id === sampleId ? "border-brand bg-brand-tint font-semibold text-brand" : "border-line text-soft hover:border-brand hover:text-brand")}
            >
              {s.title}
            </button>
          ))}
        <Link to="/samples" className="px-1 py-1 text-sm font-semibold text-brand underline-offset-4 hover:underline">
          {t.scan.moreSamples}
        </Link>
      </div>
      <textarea
        aria-label={t.scan.inputLabel}
        placeholder={t.scan.placeholder}
        className={`${FIELD} min-h-24 py-2.5`}
        rows={3}
        maxLength={MAX_LENGTH}
        value={text}
        onChange={(e) => {
          setText(e.target.value);
          setSampleId(null); // it is no longer the prepared sample
        }}
      />
      <div className="mt-3 flex flex-wrap items-center gap-2">
        <Button kind="primary" busy={analyze.isPending} disabled={!text.trim()} onClick={() => analyze.mutate()}>
          {t.scan.analyze}
        </Button>
        <Button disabled={!text} onClick={clear}>
          {t.scan.clear}
        </Button>
        <span className="text-sm text-soft">{t.scan.withoutSending}</span>
      </div>
      {analyze.error && (
        <div className="mt-3">
          <Problem error={analyze.error} />
        </div>
      )}
    </Card>
  );
}

// --- Screening history ---

type HistoryProps = {
  items: RunItem[];
  loading: boolean;
  filter: Filter;
  onFilter: (filter: Filter) => void;
  selected: number | null;
  onSelect: (position: number) => void;
  onExport: () => void;
};

function History({ items, loading, filter, onFilter, selected, onSelect, onExport }: HistoryProps) {
  const t = useText();
  const [page, setPage] = useState(1);
  useEffect(() => setPage(1), [filter]);
  const found = items.filter((i) => (filter.level === "all" || (filter.level === "review" ? needsReview(i) : i.level === filter.level)) && (filter.warned === "all" || i.warned)).reverse();
  const head = "px-3 py-2 text-left font-semibold whitespace-nowrap";
  return (
    <Card
      title={t.scan.history}
      aside={
        <div className="flex flex-wrap items-center gap-2">
          <Select
            label={t.scan.filterLevel}
            hideLabel
            value={filter.level}
            options={[["all", t.scan.allLevels], ["review", t.scan.needsReview], ...(["high", "uncertain", "low", "insufficient"] as const).map((level) => [level, t.level[level]] as const)]}
            onChange={(level) => onFilter({ ...filter, level })}
          />
          <Select label={t.scan.filterWarning} hideLabel value={filter.warned} options={[["all", t.scan.anyWarning], ["yes", t.scan.onlyWarnings]]} onChange={(warned) => onFilter({ ...filter, warned })} />
          <Button icon={Download} onClick={onExport}>
            {t.common.export}
          </Button>
        </div>
      }
    >
      {loading ? (
        <Loading />
      ) : found.length === 0 ? (
        <Empty>{items.length === 0 ? t.scan.nothingYet : t.scan.noMatch}</Empty>
      ) : (
        <div className="-mx-4 overflow-x-auto sm:mx-0">
          <table className="w-full min-w-[40rem]">
            <thead className="bg-page text-sm text-soft">
              <tr>
                <th className={`${head} rounded-l-lg`}>{t.scan.colMessage}</th>
                <th className={head}>{t.scan.colLanguage}</th>
                <th className={head}>{t.scan.colRisk}</th>
                <th className={head}>{t.scan.colWarning}</th>
                <th className={`${head} rounded-r-lg`}>{t.scan.colAction}</th>
              </tr>
            </thead>
            <tbody>
              {found.slice((page - 1) * ROWS, page * ROWS).map((item) => (
                <tr key={item.position} onClick={() => onSelect(item.position)} className={cx("cursor-pointer border-b border-line", item.position === selected ? "bg-brand-tint" : "hover:bg-page")}>
                  <td className="w-full max-w-0 px-3 py-2.5">
                    <button type="button" aria-current={item.position === selected || undefined} className="block w-full text-left">
                      <span className="font-semibold">{item.msg_id}</span>
                      <span className="block truncate text-sm text-soft">{item.text}</span>
                    </button>
                  </td>
                  <td className="px-3 text-sm whitespace-nowrap">{t.language[item.language]}</td>
                  <td className="px-3">
                    <LevelChip level={item.level} score={item.score} />
                  </td>
                  <td className="px-3">
                    <WarningChip warned={item.warned} />
                  </td>
                  <td className="px-3 whitespace-nowrap">
                    <Action id={item.recommendation} />
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
      <Pager page={page} pageSize={ROWS} total={found.length} onPage={setPage} />
    </Card>
  );
}

// --- Selected item ---

function SelectedItem({ runId, position }: { runId: number | null; position: number | null }) {
  const t = useText();
  const item = useRunItem(runId, position);
  if (item.error) return <Problem error={item.error} retry={() => void item.refetch()} />;
  if (!item.data || runId === null) return <Card title={t.scan.selected}><Loading /></Card>;
  return (
    <Selected title={item.data.msg_id} tag={t.scan.uciLabel(t.label[item.data.label])} analysis={item.data.analysis} source={{ run_id: runId, position: item.data.position }} />
  );
}

function Selected({ title, tag, analysis, source, onClear }: { title: string; tag: ReactNode; analysis: Analysis; source: Source; onClear?: () => void }) {
  const t = useText();
  const [saving, setSaving] = useState(false);
  useEffect(() => setSaving(false), [analysis]);
  return (
    <Card aria-label={t.scan.selected}>
      <div className="mb-3">
        <p className="text-sm font-medium text-soft">{t.scan.selected}</p>
        <h2 className="text-xl font-bold">{title}</h2>
        <p className="text-sm text-soft">{tag}</p>
      </div>
      <AnalysisView analysis={analysis} />
      <div className="mt-5">
        {saving ? (
          <SaveCase source={source} onClose={() => setSaving(false)} />
        ) : (
          <div className="grid grid-cols-2 gap-2">
            <Button kind="primary" onClick={() => setSaving(true)} className={cx(!onClear && "col-span-2")}>
              {t.save.action}
            </Button>
            {onClear && <Button onClick={onClear}>{t.scan.clear}</Button>}
            <Link to="/guide" className="col-span-2 inline-flex h-10 items-center justify-center rounded-lg border border-line font-semibold text-brand hover:bg-brand-tint">
              {t.scan.safetyTips}
            </Link>
          </div>
        )}
      </div>
      <p className="mt-4 border-t border-line pt-3 text-xs text-soft">
        {t.result.versions(t.model[analysis.versions.model], analysis.versions.model_version, analysis.versions.ruleset_version)}
      </p>
    </Card>
  );
}
