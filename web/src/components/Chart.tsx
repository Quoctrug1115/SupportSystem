// A chart with a hover tooltip and the same numbers as a table.

import { LineChart, ScatterChart } from "echarts/charts";
import { GridComponent, MarkAreaComponent, MarkLineComponent, TooltipComponent } from "echarts/components";
import { type EChartsCoreOption, init, use } from "echarts/core";
import { SVGRenderer } from "echarts/renderers";
import { useEffect, useRef, useState } from "react";
import { useText } from "../i18n";

use([LineChart, ScatterChart, GridComponent, MarkAreaComponent, MarkLineComponent, TooltipComponent, SVGRenderer]);

export const COLOR = { one: "#2a5bca", two: "#e8702a", three: "#00a58a", ink: "#14284b", soft: "#56657f", grid: "#e4eaf3", axis: "#b9c5d6" };
const FONT = { fontFamily: "Be Vietnam Pro, system-ui, sans-serif", color: COLOR.soft, fontSize: 12 };

export const axis = (name: string, extra: object = {}) => ({
  name,
  nameLocation: "middle",
  nameTextStyle: { ...FONT, fontWeight: 500 },
  axisLabel: FONT,
  axisLine: { lineStyle: { color: COLOR.axis } },
  axisTick: { show: false },
  splitLine: { lineStyle: { color: COLOR.grid } },
  ...extra,
});

/** A dashed vertical or horizontal line that ends in its name. */
export const reference = (lines: { at: number; name: string; along: "xAxis" | "yAxis" }[]) => ({
  silent: true,
  symbol: "none",
  animation: false,
  lineStyle: { color: COLOR.soft, type: [6, 4], width: 1.5 },
  label: { ...FONT, formatter: "{b}", position: "end" },
  data: lines.map(({ at, name, along }) => ({ name, [along]: at })),
});

/** Tooltips are built as elements, so message text can never become HTML. */
export function tooltip(title: string, rows: { color?: string; name: string; value: string }[], note?: string): HTMLElement {
  const box = document.createElement("div");
  box.className = "max-w-72 text-sm whitespace-normal text-ink";
  const head = box.appendChild(document.createElement("p"));
  head.className = "font-semibold";
  head.textContent = title;
  for (const { color, name, value } of rows) {
    const row = box.appendChild(document.createElement("p"));
    row.className = "flex items-center gap-2";
    if (color) {
      const key = row.appendChild(document.createElement("span"));
      key.className = "h-0.5 w-3 shrink-0";
      key.style.background = color;
    }
    const strong = row.appendChild(document.createElement("strong"));
    strong.textContent = value;
    row.appendChild(document.createElement("span")).textContent = name;
  }
  if (note) {
    const text = box.appendChild(document.createElement("p"));
    text.className = "mt-1 text-soft";
    text.textContent = note;
  }
  return box;
}

type Props = {
  label: string;
  option: EChartsCoreOption;
  height?: number;
  legend?: { color: string; name: string; dot?: boolean }[];
  table: { head: string[]; rows: (string | number)[][] };
  onPoint?: (data: unknown) => void;
};

export function Chart({ label, option, height = 280, legend, table, onPoint }: Props) {
  const t = useText();
  const box = useRef<HTMLDivElement>(null);
  const chart = useRef<ReturnType<typeof init> | null>(null);
  const click = useRef(onPoint);
  const [asTable, setAsTable] = useState(false);

  useEffect(() => {
    click.current = onPoint;
  });
  useEffect(() => {
    if (asTable || !box.current) return;
    const made = init(box.current, null, { renderer: "svg" });
    chart.current = made;
    made.on("click", (event) => click.current?.(event.data));
    const watch = new ResizeObserver(() => made.resize());
    watch.observe(box.current);
    return () => {
      watch.disconnect();
      made.dispose();
      chart.current = null;
    };
  }, [asTable]);
  useEffect(() => {
    chart.current?.setOption(
      { animation: false, textStyle: FONT, tooltip: { backgroundColor: "#fff", borderColor: "#d8e1ee", padding: 10, extraCssText: "box-shadow: 0 4px 16px rgb(20 40 75 / .12)" }, ...option },
      true,
    );
  }, [option, asTable]);

  return (
    <div>
      <div className="mb-1 flex flex-wrap items-center justify-between gap-x-4 gap-y-1 text-sm">
        <div className="flex flex-wrap gap-x-4 text-soft">
          {legend?.map(({ color, name, dot }) => (
            <span key={name} className="flex items-center gap-1.5">
              <span className={dot ? "size-2.5 rounded-full" : "h-0.5 w-4"} style={{ background: color }} aria-hidden />
              {name}
            </span>
          ))}
        </div>
        <button type="button" aria-pressed={asTable} onClick={() => setAsTable(!asTable)} className="ml-auto font-semibold text-brand hover:underline">
          {asTable ? t.common.asChart : t.common.asTable}
        </button>
      </div>
      {asTable ? (
        <div className="overflow-auto" style={{ maxHeight: height }}>
          <table className="w-full text-sm">
            <thead className="sticky top-0 bg-page text-left text-soft">
              <tr>
                {table.head.map((name) => (
                  <th key={name} className="px-3 py-1.5 font-semibold">
                    {name}
                  </th>
                ))}
              </tr>
            </thead>
            <tbody>
              {table.rows.map((row, i) => (
                <tr key={i} className="border-b border-line">
                  {row.map((cell, j) => (
                    <td key={j} className="px-3 py-1 tabular-nums">
                      {cell}
                    </td>
                  ))}
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      ) : (
        <div ref={box} role="img" aria-label={label} style={{ height }} />
      )}
    </div>
  );
}
