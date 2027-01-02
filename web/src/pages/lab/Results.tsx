// What training measured, on real English messages only.

import { useMemo, useState } from "react";
import type { ModelKey, ModelLab, ModelResult } from "../../api/client";
import { useLab } from "../../api/queries";
import { axis, Chart, COLOR, reference, tooltip } from "../../components/Chart";
import { Interval } from "../../components/Interval";
import { LevelChip } from "../../components/results";
import { Card, Choices, cx, Loading, Problem } from "../../components/ui";
import { useText } from "../../i18n";
import { number, percent } from "../../lib/format";

const METRICS = ["macro_f1", "precision", "recall", "fpr"] as const;
const TENTHS = { customValues: [0, 20, 40, 60, 80, 100], color: COLOR.soft };
const SCALE = { macro_f1: [0.9, 1], precision: [0.9, 1], recall: [0.75, 1], fpr: [0, 0.015] } as const;

export function Results() {
  const t = useText();
  const lab = useLab();
  const [key, setKey] = useState<ModelKey>("logreg");
  if (lab.error) return <Problem error={lab.error} retry={() => void lab.refetch()} />;
  if (!lab.data) return <Loading />;
  const model = lab.data.test.models.find((m) => m.key === key) as ModelResult;
  const validation = lab.data.validation.models.find((m) => m.key === key) as ModelResult;
  return (
    <div className="space-y-4">
      <Compare lab={lab.data} />
      <div className="flex flex-wrap items-center gap-3">
        <span className="font-semibold">{t.lab.detailsOf}</span>
        <Choices label={t.lab.detailsOf} value={key} options={(["nb", "logreg", "svm"] as const).map((k) => [k, t.model[k]] as const)} onChange={setKey} />
      </div>
      <div className="grid items-start gap-4 lg:grid-cols-2">
        <ConfusionMatrix model={model} />
        <Bands model={model} low={lab.data.low} high={lab.data.high} />
        <ThresholdCurve model={validation} />
        <Calibration model={validation} />
      </div>
      <Method lab={lab.data} />
    </div>
  );
}

function Compare({ lab }: { lab: ModelLab }) {
  const t = useText();
  const { test } = lab;
  const unclear = test.models.every((m) => m.key === lab.default_model || (m.difference_ci95.low <= 0 && m.difference_ci95.high >= 0));
  return (
    <Card title={t.lab.compareTitle}>
      <p className="mb-4 max-w-[75ch] text-soft">{t.lab.compareText(number(test.messages), test.messages - test.spam, test.spam)}</p>
      <div className="-mx-4 overflow-x-auto sm:mx-0">
        <table className="w-full min-w-[58rem]">
          <thead className="bg-page text-left text-sm text-soft">
            <tr>
              <th className="rounded-l-lg px-3 py-2 font-semibold">{t.lab.model}</th>
              {METRICS.map((metric) => (
                <th key={metric} className="px-3 font-semibold" title={t.lab.metricHelp[metric]}>
                  {t.lab.metric[metric]}
                </th>
              ))}
              <th className="rounded-r-lg px-3 text-right font-semibold whitespace-nowrap">{t.lab.speed}</th>
            </tr>
          </thead>
          <tbody>
            {test.models.map((m) => (
              <tr key={m.key} className="border-b border-line">
                <th scope="row" className="px-3 py-3 text-left whitespace-nowrap">
                  <span className="font-semibold">{t.model[m.key]}</span>
                  {m.key === lab.default_model && <span className="block text-xs font-medium text-brand">{t.lab.inUse}</span>}
                </th>
                {METRICS.map((metric) => {
                  const { low, high } = m.ci95[metric];
                  const show = (x: number) => (metric === "macro_f1" ? x.toFixed(3) : percent(x, metric === "fpr" ? 2 : 1));
                  return (
                    <td key={metric} className="w-[19%] px-3 py-2.5" title={t.lab.interval(show(low), show(high))}>
                      <span className="font-semibold tabular-nums">{show(m[metric])}</span>{" "}
                      <span className="text-xs whitespace-nowrap text-soft tabular-nums">
                        {show(low)}–{show(high)}
                      </span>
                      <Interval value={m[metric]} low={low} high={high} min={SCALE[metric][0]} max={SCALE[metric][1]} strong={m.key === lab.default_model} />
                    </td>
                  );
                })}
                <td className="px-3 text-right whitespace-nowrap tabular-nums">{m.ms_per_message === null ? "—" : `${m.ms_per_message.toFixed(2)} ms`}</td>
              </tr>
            ))}
            <tr className="text-soft">
              <th scope="row" className="px-3 py-3 text-left font-medium">{t.lab.baseline}</th>
              <td className="px-3 tabular-nums">{test.always_ham_macro_f1.toFixed(3)}</td>
              <td className="px-3">—</td>
              <td className="px-3 tabular-nums">0.0%</td>
              <td className="px-3 tabular-nums">0.00%</td>
              <td />
            </tr>
          </tbody>
        </table>
      </div>
      <p className="mt-3 max-w-[75ch] text-sm text-soft">
        {t.lab.intervalHelp} {unclear && <strong className="font-semibold text-ink">{t.lab.noWinner}</strong>} {t.lab.baselineHelp(percent(test.always_ham_accuracy))}
      </p>
    </Card>
  );
}

function ConfusionMatrix({ model }: { model: ModelResult }) {
  const t = useText();
  const { tn, fp, fn, tp } = model.confusion;
  const cell = (count: number, row: number, correct: boolean, name: string) => {
    const share = count / row;
    return (
      <td className="p-1">
        <div
          className="rounded-lg px-4 py-4 text-center"
          style={{ background: `color-mix(in oklab, ${correct ? COLOR.one : COLOR.two} ${Math.round(16 + 84 * Math.sqrt(share))}%, white)`, color: share > 0.4 ? "#fff" : COLOR.ink }}
        >
          <span className="block text-2xl font-bold">{number(count)}</span>
          <span className="block text-sm">{percent(share)}</span>
          <span className="block text-xs">{name}</span>
        </div>
      </td>
    );
  };
  return (
    <Card title={t.lab.confusion}>
      <table className="w-full table-fixed">
        <thead className="text-sm text-soft">
          <tr>
            <td className="w-24 sm:w-32" />
            <th className="pb-1 font-semibold">{t.lab.saysHam}</th>
            <th className="pb-1 font-semibold">{t.lab.saysSpam}</th>
          </tr>
        </thead>
        <tbody>
          <tr>
            <th scope="row" className="pr-2 text-left text-sm font-semibold text-soft">{t.lab.isHam}</th>
            {cell(tn, tn + fp, true, t.lab.correct)}
            {cell(fp, tn + fp, false, t.lab.falseAlarm)}
          </tr>
          <tr>
            <th scope="row" className="pr-2 text-left text-sm font-semibold text-soft">{t.lab.isSpam}</th>
            {cell(fn, fn + tp, false, t.lab.missed)}
            {cell(tp, fn + tp, true, t.lab.caught)}
          </tr>
        </tbody>
      </table>
      <p className="mt-3 text-sm text-soft">{t.lab.confusionText(tp, tp + fn, fp, fp + tn)}</p>
    </Card>
  );
}

function Bands({ model, low, high }: { model: ModelResult; low: number; high: number }) {
  const t = useText();
  const total = Object.values(model.bands).reduce((sum, b) => sum + b.ham + b.spam, 0);
  const review = ["uncertain", "insufficient"].reduce((sum, level) => sum + (model.bands[level]?.ham ?? 0) + (model.bands[level]?.spam ?? 0), 0);
  return (
    <Card title={t.lab.bands} aria-label={t.lab.bands}>
      <table className="w-full">
        <thead className="bg-page text-right text-sm text-soft">
          <tr>
            <th className="rounded-l-lg px-2 py-2 text-left font-semibold sm:px-3">{t.result.spamScore}</th>
            <th className="px-2 font-semibold sm:px-3">{t.label.ham}</th>
            <th className="rounded-r-lg px-2 font-semibold sm:px-3">{t.label.spam}</th>
          </tr>
        </thead>
        <tbody>
          {(["low", "uncertain", "high", "insufficient"] as const).map((level) => (
            <tr key={level} className="border-b border-line">
              <th scope="row" className="px-2 py-3 text-left sm:px-3">
                <LevelChip level={level} />
              </th>
              <td className={cx("px-2 text-right tabular-nums sm:px-3", level === "high" && "font-bold text-high")}>{number(model.bands[level]?.ham ?? 0)}</td>
              <td className={cx("px-2 text-right tabular-nums sm:px-3", level === "low" && "font-bold text-high")}>{number(model.bands[level]?.spam ?? 0)}</td>
            </tr>
          ))}
        </tbody>
      </table>
      <p className="mt-3 text-sm text-soft">{t.lab.bandsText(number(100 * low), number(100 * high), review, number(total), percent(review / total))}</p>
    </Card>
  );
}

function ThresholdCurve({ model }: { model: ModelResult }) {
  const t = useText();
  const series = [
    { key: "precision", color: COLOR.one },
    { key: "recall", color: COLOR.two },
    { key: "macro_f1", color: COLOR.three },
  ] as const;
  const option = useMemo(
    () => ({
      grid: { left: 48, right: 16, top: 26, bottom: 44 },
      xAxis: axis(t.lab.threshold, { type: "value", min: 0, max: 100, nameGap: 28, splitLine: { show: false } }),
      yAxis: axis("", { type: "value", min: 0.5, max: 1 }),
      tooltip: {
        trigger: "axis",
        formatter: ([first]: { dataIndex: number }[]) => {
          const point = model.threshold_curve[first?.dataIndex ?? 0];
          if (!point) return "";
          return tooltip(t.lab.atThreshold(number(100 * point.threshold)), [...series.map(({ key, color }) => ({ color, name: t.lab.metric[key], value: point[key].toFixed(3) })), { name: t.lab.metric.fpr, value: percent(point.fpr, 2) }]);
        },
      },
      series: series.map(({ key, color }, i) => ({
        type: "line",
        name: t.lab.metric[key],
        data: model.threshold_curve.map((p) => [100 * p.threshold, p[key]]),
        showSymbol: false,
        symbolSize: 8,
        lineStyle: { width: 2, color },
        itemStyle: { color },
        markLine: i === 0 ? reference([{ at: 50, name: t.lab.usedForComparison, along: "xAxis" }]) : undefined,
      })),
    }),
    [model, t],
  );
  return (
    <Card title={t.lab.curveTitle}>
      <p className="mb-3 text-soft">{t.lab.curveText}</p>
      <Chart
        label={t.lab.curveTitle}
        option={option}
        legend={series.map(({ key, color }) => ({ color, name: t.lab.metric[key] }))}
        table={{
          head: [t.lab.threshold, t.lab.metric.precision, t.lab.metric.recall, t.lab.metric.macro_f1, t.lab.metric.fpr],
          rows: model.threshold_curve.map((p) => [number(100 * p.threshold), p.precision.toFixed(3), p.recall.toFixed(3), p.macro_f1.toFixed(3), percent(p.fpr, 2)]),
        }}
      />
    </Card>
  );
}

function Calibration({ model }: { model: ModelResult }) {
  const t = useText();
  const option = useMemo(
    () => ({
      grid: { left: 52, right: 16, top: 26, bottom: 44 },
      // A little room on each side, so that the dots in the corners do not cover the labels.
      xAxis: axis(t.lab.averageScore, { type: "value", min: -5, max: 105, nameGap: 28, axisLabel: TENTHS, splitLine: { show: false } }),
      yAxis: axis(t.lab.reallySpam, { type: "value", min: -5, max: 105, nameGap: 38, axisLabel: TENTHS, splitLine: { show: false } }),
      tooltip: {
        trigger: "item",
        formatter: ({ dataIndex }: { dataIndex: number }) => {
          const bin = model.calibration[dataIndex];
          if (!bin) return "";
          return tooltip(t.lab.binMessages(bin.count), [{ name: t.lab.averageScore, value: number(100 * bin.predicted) }, { name: t.lab.reallySpam, value: percent(bin.observed, 0) }]);
        },
      },
      series: [
        { type: "line", data: [[0, 0], [100, 100]], showSymbol: false, silent: true, tooltip: { show: false }, lineStyle: { color: COLOR.soft, type: [6, 4], width: 1.5 } },
        {
          type: "scatter",
          data: model.calibration.map((b) => [100 * b.predicted, 100 * b.observed, b.count]),
          symbolSize: (value: number[]) => 9 + 4 * Math.log10(value[2] ?? 1),
          itemStyle: { color: COLOR.one, borderColor: "#fff", borderWidth: 2, opacity: 1 },
        },
      ],
    }),
    [model, t],
  );
  return (
    <Card title={t.lab.calibrationTitle}>
      <p className="mb-3 text-soft">{t.lab.calibrationText(percent(model.ece))}</p>
      <Chart
        label={t.lab.calibrationTitle}
        option={option}
        legend={[{ color: COLOR.one, name: t.lab.groups, dot: true }]}
        table={{ head: [t.lab.averageScore, t.lab.reallySpam, t.scan.messages], rows: model.calibration.map((b) => [number(100 * b.predicted, 1), percent(b.observed), b.count]) }}
      />
    </Card>
  );
}

function Method({ lab }: { lab: ModelLab }) {
  const t = useText();
  const { dataset: d, split_study: study, rule_false_alarms: alarms } = lab;
  return (
    <div className="grid items-start gap-4 lg:grid-cols-2">
      <Card title={t.lab.splitTitle}>
        <p className="mb-3 text-soft">{t.lab.splitText}</p>
        <table className="w-full">
          <thead className="bg-page text-right text-sm text-soft">
            <tr>
              <th className="rounded-l-lg px-3 py-2 text-left font-semibold">{t.lab.splitMethod}</th>
              <th className="px-3 font-semibold">{t.lab.metric.macro_f1}</th>
              <th className="rounded-r-lg px-3 font-semibold">{t.lab.metric.fpr}</th>
            </tr>
          </thead>
          <tbody className="text-right tabular-nums">
            <tr className="border-b border-line">
              <th scope="row" className="px-3 py-2.5 text-left font-medium">{t.lab.splitRandom}</th>
              <td className="px-3">{study.random_macro_f1.toFixed(3)}</td>
              <td className="px-3">{percent(study.random_fpr, 2)}</td>
            </tr>
            <tr className="border-b border-line font-semibold">
              <th scope="row" className="px-3 py-2.5 text-left">{t.lab.splitCluster}</th>
              <td className="px-3">{study.cluster_macro_f1.toFixed(3)}</td>
              <td className="px-3">{percent(study.cluster_fpr, 2)}</td>
            </tr>
          </tbody>
        </table>
      </Card>
      <Card title={t.lab.dataTitle}>
        <ul className="list-disc space-y-1.5 pl-5">
          <li>{t.lab.dataCounts(number(d.raw), number(d.unique), number(d.spam))}</li>
          <li>{t.lab.dataSplit(number(d.train), number(d.validation), number(d.test))}</li>
          <li>{t.lab.rulesAlarms(alarms.warned, alarms.ham)}</li>
          <li>{t.lab.noFraudLabels}</li>
        </ul>
        <p className="mt-3 text-sm wrap-anywhere text-soft">
          {d.citation} {t.lab.license(d.license)}
        </p>
      </Card>
    </div>
  );
}
