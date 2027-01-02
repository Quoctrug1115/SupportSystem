// Talks to the API. The access token lives only in memory. The refresh token is an HttpOnly cookie
// that this code cannot read.

import createClient from "openapi-fetch";
import type { components, paths } from "./schema";

type All = components["schemas"];
export type Analysis = All["AnalysisOut"];
export type Case = All["CaseOut"];
export type CaseDetail = All["CaseDetail"];
export type Comparison = All["Comparison"];
export type Decision = Case["decision"];
export type Language = Case["language"];
export type Level = Case["level"];
export type ModelKey = All["VersionsOut"]["model"];
export type ModelLab = All["ModelLab"];
export type ModelResult = All["ModelResult"];
export type Recommendation = Case["recommendation"];
export type Rules = All["RulesOut"];
export type Run = All["RunOut"];
export type RunItem = All["RunItemOut"];
export type RunSettings = Run["settings"];
export type Sample = All["SampleOut"];
export type Spread = All["Spread"];
export type Sweep = All["SweepOut"];
export type Thresholds = All["ThresholdsOut"];
export type User = All["UserOut"];

export class ApiError extends Error {
  constructor(readonly code: string, detail: string, readonly status = 0) {
    super(detail);
  }
}

const REMEMBER = "messagesafe.signed-in"; // only says that a session may exist, it is not a secret
const EARLY_MS = 30_000;

let access: { token: string; until: number } | null = null;
let refreshing: Promise<User | null> | null = null;
let onSignedOut = () => {};

export function whenSignedOut(listener: () => void) {
  onSignedOut = listener;
}

const options = { baseUrl: location.origin, fetch: (request: Request) => fetch(request) };
const plain = createClient<paths>(options);
export const api = createClient<paths>(options);

api.use({
  async onRequest({ request }) {
    if (!access || access.until < Date.now()) await restoreSession();
    if (access) request.headers.set("Authorization", `Bearer ${access.token}`);
    return request;
  },
  onResponse({ response }) {
    if (response.status === 401) forget();
  },
});

/** Wait for an API answer. Problems become an ApiError with a code the interface can translate. */
export async function ok<T>(request: Promise<{ data?: T; error?: unknown; response: Response }>): Promise<T> {
  let answer;
  try {
    answer = await request;
  } catch (error) {
    throw error instanceof ApiError ? error : new ApiError("offline", "The server cannot be reached.");
  }
  if (answer.response.ok) return answer.data as T;
  const problem = (answer.error ?? {}) as { code?: string; detail?: string };
  // A proxy answers 502-504 when the API behind it is not running.
  if (answer.response.status >= 502) throw new ApiError("offline", "The server cannot be reached.", answer.response.status);
  throw new ApiError(problem.code ?? "server", problem.detail ?? "Something went wrong on the server.", answer.response.status);
}

function keep(answer: All["TokenOut"]): User {
  access = { token: answer.access_token, until: Date.now() + answer.expires_in * 1000 - EARLY_MS };
  localStorage.setItem(REMEMBER, "1");
  return answer.user;
}

function forget() {
  access = null;
  localStorage.removeItem(REMEMBER);
  onSignedOut();
}

export async function signIn(username: string, password: string): Promise<User> {
  return keep(await ok(plain.POST("/api/v1/auth/login", { body: { username, password, client: "web" } })));
}

/** Get a new access token with the cookie. Requests that need one at the same moment share the same call. */
export function restoreSession(): Promise<User | null> {
  if (!localStorage.getItem(REMEMBER)) return Promise.resolve(null);
  refreshing ??= ok(plain.POST("/api/v1/auth/refresh"))
    .then(keep)
    .catch((error: ApiError) => {
      if (error.status !== 401) throw error;
      forget();
      return null;
    })
    .finally(() => (refreshing = null));
  return refreshing;
}

export async function signOut(): Promise<void> {
  try {
    await ok(api.POST("/api/v1/auth/logout"));
  } finally {
    forget();
  }
}

export async function download(path: "/api/v1/cases/export.csv" | `/api/v1/runs/${number}/export.csv`): Promise<void> {
  if (!access || access.until < Date.now()) await restoreSession();
  const response = await fetch(path, { headers: { Authorization: `Bearer ${access?.token}` } });
  if (!response.ok) throw new ApiError("server", "The file could not be created.", response.status);
  const name = /filename="(.+)"/.exec(response.headers.get("Content-Disposition") ?? "")?.[1] ?? "messagesafe.csv";
  const link = Object.assign(document.createElement("a"), { href: URL.createObjectURL(await response.blob()), download: name });
  link.click();
  setTimeout(() => URL.revokeObjectURL(link.href), 10_000);
}
