import { beforeEach, expect, test, vi } from "vitest";

const user = { username: "viewer", name: "Demo Viewer", role: "viewer" };
const answer = (status: number, body: unknown) => new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });
const token = (value: string, seconds = 900) => answer(200, { access_token: value, expires_in: seconds, refresh_token: null, user });

type Server = (path: string, request: Request) => Response | Promise<Response>;
let client: typeof import("./client");
let calls: string[];

/** Load the client again, as after opening the page, and answer its requests with this function. */
async function open(server: Server, signedIn = true) {
  vi.resetModules();
  localStorage.clear();
  if (signedIn) localStorage.setItem("messagesafe.signed-in", "1");
  calls = [];
  vi.stubGlobal("fetch", async (request: Request) => {
    const path = new URL(request.url).pathname.replace("/api/v1", "");
    calls.push(path);
    return server(path, request);
  });
  client = await import("./client");
}

beforeEach(() => vi.unstubAllGlobals());

test("requests at the same moment share one refresh", async () => {
  const used: (string | null)[] = [];
  await open((path, request) => {
    if (path === "/auth/refresh") return token("A");
    used.push(request.headers.get("Authorization"));
    return answer(200, []);
  });
  await Promise.all([client.ok(client.api.GET("/api/v1/samples")), client.ok(client.api.GET("/api/v1/rules")), client.ok(client.api.GET("/api/v1/auth/me"))]);
  expect(calls.filter((path) => path === "/auth/refresh")).toHaveLength(1);
  expect(used).toEqual(["Bearer A", "Bearer A", "Bearer A"]);
});

test("a token that is about to expire is replaced before the next request", async () => {
  await open((path) => (path === "/auth/login" ? token("old", 20) : path === "/auth/refresh" ? token("new") : answer(200, [])), false);
  await client.signIn("viewer", "secret");
  await client.ok(client.api.GET("/api/v1/samples"));
  await client.ok(client.api.GET("/api/v1/samples"));
  expect(calls).toEqual(["/auth/login", "/auth/refresh", "/samples", "/samples"]);
});

test("a rejected session signs the user out", async () => {
  await open(() => answer(401, { code: "signed_out", detail: "" }));
  const signedOut = vi.fn();
  client.whenSignedOut(signedOut);
  expect(await client.restoreSession()).toBeNull();
  expect(signedOut).toHaveBeenCalledOnce();
  await client.restoreSession();
  expect(calls).toHaveLength(1); // it does not ask again
});

test("an unreachable server does not sign the user out", async () => {
  await open(() => Promise.reject(new TypeError("Failed to fetch")));
  await expect(client.ok(client.api.GET("/api/v1/samples"))).rejects.toMatchObject({ code: "offline" });
  await open(() => answer(502, {}));
  await expect(client.ok(client.api.GET("/api/v1/samples"))).rejects.toMatchObject({ code: "offline" });
  expect(localStorage.getItem("messagesafe.signed-in")).toBe("1");
});

test("problems keep the code from the API", async () => {
  await open((path) => (path === "/auth/refresh" ? token("A") : answer(409, { code: "rules_changed", detail: "Changed in the meantime" })));
  await expect(client.ok(client.api.GET("/api/v1/rules"))).rejects.toMatchObject({ code: "rules_changed", message: "Changed in the meantime", status: 409 });
});
