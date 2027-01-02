// Two lists: the messages prepared for the demo, and the cases this user saved.

import { useMutation, useQueryClient } from "@tanstack/react-query";
import { Download, Trash2 } from "lucide-react";
import { useEffect, useState } from "react";
import { useSearchParams } from "react-router";
import { api, type CaseDetail, type Decision, download, type Level, type ModelKey, ok, type Sample } from "../api/client";
import { useCase, useCases, useCaseSummary, useSampleAnalysis, useSamples } from "../api/queries";
import { AnalysisView } from "../components/AnalysisView";
import { Action, LevelChip, WarningChip } from "../components/results";
import { DecisionFields, SaveCase } from "../components/SaveCase";
import { Button, Card, Choices, Confirm, cx, Empty, Loading, PageTitle, Pager, Problem, Select, useProblem, useToast, WithPanel } from "../components/ui";
import { useText } from "../i18n";
import { dateTime } from "../lib/format";

const HEAD = "px-3 py-2 text-left font-semibold whitespace-nowrap first:rounded-l-lg last:rounded-r-lg";

export function Samples() {
  const t = useText();
  const [params, setParams] = useSearchParams();
  const tab = params.get("tab") === "cases" ? "cases" : "samples";
  return (
    <>
      <PageTitle title={t.samples.title}>
        <Choices label={t.samples.title} value={tab} options={[["samples", t.samples.prepared], ["cases", t.samples.mine]]} onChange={(next) => setParams(next === "cases" ? { tab: "cases" } : {})} />
      </PageTitle>
      {tab === "samples" ? <Prepared /> : <MyCases />}
    </>
  );
}

// --- Prepared samples ---

type Kind = "all" | "ham" | "spam" | "made_up";
const MODELS = ["nb", "logreg", "svm"] as const;

function Prepared() {
  const t = useText();
  const samples = useSamples();
  const [kind, setKind] = useState<Kind>("all");
  const [id, setId] = useState("S01");
  const [model, setModel] = useState<ModelKey>("logreg");
  const [saving, setSaving] = useState(false);
  const analysis = useSampleAnalysis(id, model);
  const selected = samples.data?.find((s) => s.id === id);
  const shown = samples.data?.filter((s) => kind === "all" || (kind === "made_up" ? s.source === "made_up" : s.label === kind)) ?? [];

  if (samples.isPending) return <Loading />;
  if (samples.error) return <Problem error={samples.error} retry={() => void samples.refetch()} />;
  return (
    <WithPanel
      panel={
        <Card aria-label={selected?.title}>
          <h2 className="text-xl font-bold">{selected?.title}</h2>
          <p className="mb-3 text-sm text-soft">{selected && <Origin sample={selected} />}</p>
          {selected?.translation && <p className="mb-3 text-sm text-soft">{t.samples.translation(selected.translation)}</p>}
          <div className="mb-4">
            <Select label={t.samples.explainWith} value={model} options={MODELS.map((key) => [key, t.model[key]] as const)} onChange={setModel} />
          </div>
          <Problem error={analysis.error} />
          {analysis.data && <AnalysisView analysis={analysis.data} />}
          <div className="mt-5">
            {saving ? <SaveCase source={{ sample_id: id }} model={model} onClose={() => setSaving(false)} /> : <Button kind="primary" className="w-full" onClick={() => setSaving(true)}>{t.save.action}</Button>}
          </div>
        </Card>
      }
    >
      <Card
        title={t.samples.compare}
        aside={<Select label={t.samples.show} hideLabel value={kind} options={[["all", t.samples.all], ["ham", t.samples.onlyHam], ["spam", t.samples.onlySpam], ["made_up", t.samples.onlyMadeUp]]} onChange={setKind} />}
      >
        <p className="mb-3 max-w-[70ch] text-soft">{t.samples.compareText}</p>
        <div className="-mx-4 overflow-x-auto sm:mx-0">
          <table className="w-full min-w-[46rem]">
            <thead className="bg-page text-sm text-soft">
              <tr>
                <th className={HEAD}>{t.scan.colMessage}</th>
                <th className={HEAD}>{t.samples.label}</th>
                {MODELS.map((key) => (
                  <th key={key} className={cx(HEAD, "text-right")} title={t.model[key]}>
                    {t.modelShort[key]}
                  </th>
                ))}
                <th className={HEAD}>{t.scan.colWarning}</th>
                <th className={HEAD}>{t.scan.colAction}</th>
              </tr>
            </thead>
            <tbody>
              {shown.map((s) => (
                <tr
                  key={s.id}
                  onClick={() => {
                    setId(s.id);
                    setSaving(false);
                  }}
                  className={cx("cursor-pointer border-b border-line", s.id === id ? "bg-brand-tint" : "hover:bg-page")}
                >
                  <td className="w-full max-w-0 px-3 py-2.5">
                    <button type="button" aria-current={s.id === id || undefined} className="block w-full text-left">
                      <span className="block truncate font-semibold">{s.title}</span>
                      <span lang={s.language === "vi" ? "vi" : "en"} className="block truncate text-sm text-soft">
                        {s.text}
                      </span>
                    </button>
                  </td>
                  <td className="px-3 text-sm whitespace-nowrap">{s.label ? t.label[s.label] : <DemoTag />}</td>
                  {MODELS.map((key) => (
                    <td key={key} className="px-3 text-right tabular-nums">
                      {s.scores[key] ?? <span aria-label={t.level.insufficient}>—</span>}
                    </td>
                  ))}
                  <td className="px-3">
                    <WarningChip warned={s.warned} />
                  </td>
                  <td className="px-3 whitespace-nowrap">
                    <Action id={s.recommendation} />
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </Card>
    </WithPanel>
  );
}

const DemoTag = () => <span className="rounded bg-unsure-tint px-1.5 py-0.5 text-xs font-bold text-unsure">DEMO</span>;

function Origin({ sample }: { sample: Sample }) {
  const t = useText();
  if (sample.source === "made_up") return <><DemoTag /> {t.source.made_up}</>;
  return <>{t.samples.fromTest(sample.msg_id ?? "", sample.label ? t.label[sample.label] : "")}</>;
}

// --- Saved cases ---

type CaseFilter = { level: Level | "all"; warned: "all" | "yes" | "no"; decision: Decision | "all" };
const PAGE_SIZE = 10;

function MyCases() {
  const t = useText();
  const toast = useToast();
  const explain = useProblem();
  const [params, setParams] = useSearchParams();
  const [filter, setFilter] = useState<CaseFilter>({ level: "all", warned: "all", decision: "all" });
  const [page, setPage] = useState(1);
  const cases = useCases({
    level: filter.level === "all" ? undefined : filter.level,
    warned: filter.warned === "all" ? undefined : filter.warned === "yes",
    decision: filter.decision === "all" ? undefined : filter.decision,
    page,
    page_size: PAGE_SIZE,
  });
  const summary = useCaseSummary();
  const items = cases.data?.items ?? [];
  const wanted = Number(params.get("case")) || null;
  const id = wanted ?? items[0]?.id ?? null;
  const detail = useCase(id);
  const change = (next: Partial<CaseFilter>) => {
    setFilter({ ...filter, ...next });
    setPage(1);
  };
  const select = (next: number | null) => setParams(next === null ? { tab: "cases" } : { tab: "cases", case: String(next) });

  if (cases.isPending) return <Loading />;
  if (cases.error) return <Problem error={cases.error} retry={() => void cases.refetch()} />;
  if (summary.data?.total === 0) return <Card><Empty>{t.cases.none}</Empty></Card>;
  return (
    <WithPanel panel={detail.data ? <CasePanel key={detail.data.id} item={detail.data} onDeleted={() => select(null)} /> : detail.error ? <Problem error={detail.error} /> : null}>
      <Card
        title={t.samples.mine}
        aside={
          <Button icon={Download} onClick={() => download("/api/v1/cases/export.csv").catch((error) => toast(explain(error)))}>
            {t.cases.export}
          </Button>
        }
      >
        {summary.data && <p className="mb-3 text-soft">{t.cases.summary(summary.data.total, summary.data.pending, summary.data.scam_warnings)}</p>}
        <div className="mb-3 flex flex-wrap gap-2">
          <Select label={t.scan.filterLevel} hideLabel value={filter.level} options={[["all", t.scan.allLevels], ...(["high", "uncertain", "low", "insufficient"] as const).map((l) => [l, t.level[l]] as const)]} onChange={(level) => change({ level })} />
          <Select label={t.scan.filterWarning} hideLabel value={filter.warned} options={[["all", t.scan.anyWarning], ["yes", t.scan.onlyWarnings], ["no", t.cases.withoutWarning]]} onChange={(warned) => change({ warned })} />
          <Select label={t.cases.filterDecision} hideLabel value={filter.decision} options={[["all", t.cases.anyDecision], ...(["pending", "safe", "spam", "checking"] as const).map((d) => [d, t.decision[d]] as const)]} onChange={(decision) => change({ decision })} />
        </div>
        {items.length === 0 ? (
          <Empty>{t.scan.noMatch}</Empty>
        ) : (
          <div className="-mx-4 overflow-x-auto sm:mx-0">
            <table className="w-full min-w-[42rem]">
              <thead className="bg-page text-sm text-soft">
                <tr>
                  <th className={HEAD}>{t.scan.colMessage}</th>
                  <th className={HEAD}>{t.scan.colRisk}</th>
                  <th className={HEAD}>{t.scan.colWarning}</th>
                  <th className={HEAD}>{t.cases.yourDecision}</th>
                  <th className={HEAD}>{t.cases.savedAt}</th>
                </tr>
              </thead>
              <tbody>
                {items.map((c) => (
                  <tr key={c.id} onClick={() => select(c.id)} className={cx("cursor-pointer border-b border-line", c.id === id ? "bg-brand-tint" : "hover:bg-page")}>
                    <td className="w-full max-w-0 px-3 py-2.5">
                      <button type="button" aria-current={c.id === id || undefined} className="block w-full text-left">
                        <span className="font-semibold">{c.code}</span> {c.made_up && <DemoTag />}
                        <span className={cx("block truncate text-sm text-soft", c.text === null && "italic")}>{c.text ?? t.cases.textCleared}</span>
                      </button>
                    </td>
                    <td className="px-3">
                      <LevelChip level={c.level} score={c.score} />
                    </td>
                    <td className="px-3">
                      <WarningChip warned={c.warned} />
                    </td>
                    <td className={cx("px-3 text-sm whitespace-nowrap", c.decision !== "pending" && "font-semibold")}>{t.decision[c.decision]}</td>
                    <td className="px-3 text-sm whitespace-nowrap text-soft tabular-nums">{dateTime(c.created_at)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
        <Pager page={page} pageSize={PAGE_SIZE} total={cases.data.total} onPage={setPage} />
      </Card>
    </WithPanel>
  );
}

function CasePanel({ item, onDeleted }: { item: CaseDetail; onDeleted: () => void }) {
  const t = useText();
  const toast = useToast();
  const cache = useQueryClient();
  const saved = { decision: item.decision, note: item.note ?? "" };
  const [value, setValue] = useState(saved);
  const [confirming, setConfirming] = useState<"clear" | "delete" | null>(null);
  useEffect(() => setValue({ decision: item.decision, note: item.note ?? "" }), [item]);
  const path = { params: { path: { case_id: item.id } } };
  const refresh = () => cache.invalidateQueries({ queryKey: ["cases"] });

  const update = useMutation({
    mutationFn: () => ok(api.PATCH("/api/v1/cases/{case_id}", { ...path, body: { decision: value.decision, note: value.note || null } })),
    onSuccess: async () => {
      await refresh();
      toast(t.cases.updated(item.code));
    },
  });
  const clear = useMutation({
    mutationFn: () => ok(api.POST("/api/v1/cases/{case_id}/clear", path)),
    onSuccess: async () => {
      setConfirming(null);
      await refresh();
    },
  });
  const remove = useMutation({
    mutationFn: () => ok(api.DELETE("/api/v1/cases/{case_id}", path)),
    onSuccess: async () => {
      onDeleted();
      cache.removeQueries({ queryKey: ["cases", "one", item.id] });
      await refresh();
      toast(t.cases.deleted(item.code));
    },
  });

  return (
    <Card aria-label={item.code}>
      <div className="mb-3">
        <h2 className="text-xl font-bold">
          {item.code} {item.made_up && <DemoTag />}
        </h2>
        <p className="text-sm text-soft">{t.cases.savedOn(dateTime(item.created_at), item.run_code)}</p>
      </div>
      <AnalysisView analysis={item.analysis} />
      <div className="mt-5 space-y-3 border-t border-line pt-4">
        <DecisionFields value={value} onChange={setValue} />
        <Problem error={update.error ?? clear.error ?? remove.error} />
        <Button kind="primary" className="w-full" busy={update.isPending} disabled={value.decision === saved.decision && value.note === saved.note} onClick={() => update.mutate()}>
          {t.cases.saveChanges}
        </Button>
        <div className="grid grid-cols-2 gap-2">
          <Button disabled={item.text === null} onClick={() => setConfirming("clear")}>
            {t.cases.clear}
          </Button>
          <Button kind="danger" icon={Trash2} onClick={() => setConfirming("delete")}>
            {t.cases.delete}
          </Button>
        </div>
      </div>
      <p className="mt-4 border-t border-line pt-3 text-xs text-soft">
        {t.result.versions(t.model[item.analysis.versions.model], item.analysis.versions.model_version, item.analysis.versions.ruleset_version)}
      </p>
      {confirming === "clear" && <Confirm title={t.cases.clearTitle} text={t.cases.clearText} action={t.cases.clear} busy={clear.isPending} onConfirm={() => clear.mutate()} onClose={() => setConfirming(null)} />}
      {confirming === "delete" && <Confirm title={t.cases.deleteTitle(item.code)} text={t.cases.deleteText} action={t.cases.delete} busy={remove.isPending} onConfirm={() => remove.mutate()} onClose={() => setConfirming(null)} />}
    </Card>
  );
}
