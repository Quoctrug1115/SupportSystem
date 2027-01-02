// Response times and repeatability for the report: `make measure`, about a minute.
//
// Everything runs on this computer, one request after another, with the servers of the browser tests. So the numbers
// show the speed of the system itself, without a network. They are only comparable when measured on the same computer.

import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { cpus, platform, totalmem } from "node:os";
import { expect, test, type Page } from "@playwright/test";
import { PASSWORD, signIn } from "../e2e/helpers";

const API = "http://127.0.0.1:8001/api/v1";
const FILE = "../artifacts/measurements/measurements.json";
const MODELS = ["nb", "logreg", "svm"];

type Times = { times: number; median_ms: number; p95_ms: number };
type Report = {
  measured_on: string;
  computer: { processor: string; cores: number; memory_gb: number; system: string; browser: string };
  api: Record<string, Times>;
  web: Record<string, Times>;
  same_seed: { model_version: string; ruleset_version: string; repeats: number; result_codes: Record<string, string> };
};

function summary(all: number[]): Times {
  const sorted = all.toSorted((a, b) => a - b);
  const at = (share: number) => Math.round(10 * sorted[Math.ceil(share * sorted.length) - 1]!) / 10;
  return { times: sorted.length, median_ms: at(0.5), p95_ms: at(0.95) };
}

// --- API ---

let token = "";

async function call(method: string, path: string, body?: object) {
  const started = performance.now();
  const answer = await fetch(API + path, { method, headers: { "Content-Type": "application/json", Authorization: `Bearer ${token}` }, body: body && JSON.stringify(body) });
  const text = await answer.text();
  const ms = performance.now() - started;
  expect(answer.ok, `${method} ${path}: ${text.slice(0, 200)}`).toBe(true);
  return { ms, data: JSON.parse(text) };
}

/** The first two times are not counted, because they may fill a cache or open a connection. */
async function repeat(times: number, action: (i: number) => Promise<{ ms: number }>) {
  const all = [];
  for (let i = 0; i < times + 2; i++) all.push((await action(i)).ms);
  return summary(all.slice(2));
}

async function measureApi(): Promise<Report["api"]> {
  const login = () => call("POST", "/auth/login", { username: "analyst", password: PASSWORD, client: "web" });
  token = (await login()).data.access_token;
  const messages: string[] = (await call("GET", "/runs/1/items?page_size=1000")).data.items.map((item: { text: string }) => item.text);
  const message = (i: number) => messages[i % messages.length]!;
  const settings = { seed: 42, size: 160 };
  const other = (await call("POST", "/runs", { ...settings, high: 0.99 })).data.id;
  return {
    "Sign in": await repeat(20, login),
    "Analyze a message": await repeat(100, (i) => call("POST", "/analyze", { text: message(i) })),
    "Save a case": await repeat(40, (i) => call("POST", "/cases", { text: message(i) })),
    "List of saved cases": await repeat(100, () => call("GET", "/cases?page_size=20")),
    "New simulation, 160 messages": await repeat(40, (i) => call("POST", "/runs", { ...settings, seed: i })),
    "All messages of a simulation": await repeat(60, () => call("GET", "/runs/1/items?page_size=1000")),
    "Compare two simulations": await repeat(60, () => call("GET", `/runs/compare?a=1&b=${other}`)),
    "Repeat with 30 seeds": await repeat(20, () => call("POST", "/runs/sweep", { a: settings, seeds: 30 })),
    "Suggest thresholds": await repeat(20, () => call("POST", "/runs/thresholds", {})),
    "Model results": await repeat(60, () => call("GET", "/models/current")),
  };
}

// --- Web pages ---

/** Notes the moment when the last change of the page was painted, and whether an answer of the API is still missing. */
function watchPaint() {
  const state = { painted: 0, clicked: 0, waiting: 0 };
  Object.assign(window, { state });
  const fetchNow = window.fetch;
  window.fetch = async (...args) => {
    state.waiting++;
    try {
      return await fetchNow(...args);
    } finally {
      state.waiting--;
    }
  };
  addEventListener("click", () => (state.clicked = performance.now()), { capture: true });
  new MutationObserver(() => requestAnimationFrame(() => setTimeout(() => (state.painted = performance.now())))).observe(document, {
    subtree: true, childList: true, characterData: true, attributes: true,
  });
}

/** Milliseconds from the start of loading, or from the last click, until everything was on the screen. */
async function untilStill(page: Page, from: "start" | "click"): Promise<{ ms: number }> {
  type Watched = Window & { state: { painted: number; clicked: number; waiting: number } };
  const still = ([since]: string[]) => {
    const { painted, clicked, waiting } = (window as unknown as Watched).state;
    const begin = since === "click" ? clicked : 0;
    const loading = [...document.querySelectorAll("[role=status]")].some((element) => element.textContent?.includes("Loading"));
    return !loading && waiting === 0 && painted > begin && performance.now() - painted > 120 && painted - begin;
  };
  return { ms: (await (await page.waitForFunction(still, [from], { polling: 50 })).jsonValue()) as number };
}

async function measureWeb(page: Page): Promise<Report["web"]> {
  await page.addInitScript(watchPaint);
  await signIn(page, "analyst");
  const open = (path: string, proof: string) =>
    repeat(15, async () => {
      await page.goto(path);
      const time = await untilStill(page, "start");
      await expect(page.getByText(proof).first()).toBeVisible({ timeout: 1 }); // it really was finished
      return time;
    });
  const pages = {
    "Open Scan message": await open("/", "Everyday English message"),
    "Open My cases": await open("/samples?tab=cases", "MSG-"),
    "Open Safety guide": await open("/guide", "Asks for a code, password or card details"),
    "Open Test results": await open("/lab", "Macro-F1"),
    "Open Simulation": await open("/lab/simulation", "Spam caught"),
  };
  await page.goto("/");
  const samples = ["English prize spam", "Everyday English message"];
  const analyze = await repeat(15, async (i) => {
    await page.getByRole("button", { name: samples[i % 2] }).click();
    await untilStill(page, "click");
    await page.getByRole("button", { name: "Analyze sample" }).click();
    return untilStill(page, "click");
  });
  await page.goto("/lab/simulation");
  const simulate = await repeat(15, async (i) => {
    await page.getByLabel("High from").fill(`${80 + (i % 2)}`);
    await page.getByRole("button", { name: "Run simulation" }).click();
    return untilStill(page, "click");
  });
  return { ...pages, "Press Analyze sample": analyze, "Press Run simulation": simulate };
}

// --- The same seed gives the same result ---

async function measureSameSeed(repeats: number): Promise<Report["same_seed"]> {
  const codes: Record<string, string> = {};
  let versions = { model_version: "", ruleset_version: "" };
  for (const model of MODELS) {
    for (const seed of [42, 1, 2, 3, 2027]) {
      const runs = [];
      for (let i = 0; i < repeats; i++) runs.push((await call("POST", "/runs", { seed, model, size: 160 })).data);
      const different = new Set(runs.map((run) => run.fingerprint));
      expect(different.size, `${model}, seed ${seed}: ${[...different]}`).toBe(1);
      codes[`${model}, seed ${seed}`] = runs[0].fingerprint;
      versions = runs[0].versions;
    }
  }
  return { model_version: versions.model_version, ruleset_version: versions.ruleset_version, repeats, result_codes: codes };
}

test("measure", async ({ page, browser }) => {
  const api = await test.step("API", measureApi);
  const same_seed = await test.step("same seed", () => measureSameSeed(5));
  const web = await test.step("web pages", () => measureWeb(page));

  let before: Report | null = null;
  try {
    before = JSON.parse(readFileSync(FILE, "utf8"));
  } catch {
    // the first measurement
  }
  const computer = { processor: cpus()[0]!.model, cores: cpus().length, memory_gb: Math.round(totalmem() / 2 ** 30), system: platform(), browser: `Chrome ${browser.version()}` };
  const report: Report = { measured_on: new Date().toISOString().slice(0, 10), computer, api, web, same_seed };
  mkdirSync("../artifacts/measurements", { recursive: true });
  writeFileSync(FILE, JSON.stringify(report, null, 1) + "\n");

  const line = (name: string, t: Times) => `${name.padEnd(32)}${`${t.times}`.padStart(5)}${t.median_ms.toFixed(1).padStart(10)}${t.p95_ms.toFixed(1).padStart(10)}`;
  const lines = [`${computer.processor}, ${computer.cores} cores, ${computer.memory_gb} GB, ${computer.browser}`, "", "Milliseconds".padEnd(32) + "times".padStart(5) + "median".padStart(10) + "95%".padStart(10)];
  for (const part of [api, web]) lines.push(...Object.entries(part).map(([name, t]) => line(name, t)), "");
  lines.push(`Same seed: ${Object.keys(same_seed.result_codes).length} settings, each run ${same_seed.repeats} times, always gave the same result for every message.`);
  if (before?.same_seed.model_version === same_seed.model_version && before.same_seed.ruleset_version === same_seed.ruleset_version) {
    expect(same_seed.result_codes, "the last measurement gave other results").toEqual(before.same_seed.result_codes);
    lines.push(`These are also the results of the last measurement (${before.measured_on}, ${before.computer.processor}).`);
  }
  console.log(lines.join("\n") + `\n\nSaved in artifacts/measurements/measurements.json\n`);
});
