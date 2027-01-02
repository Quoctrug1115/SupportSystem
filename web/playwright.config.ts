import { defineConfig } from "@playwright/test";

// Tests of the built web app in a real Chrome. They use their own API (port 8001) and database.
const web = "http://localhost:5174";

export default defineConfig({
  testDir: "e2e",
  fullyParallel: false, // tests in one file share a user, so they run one after another
  workers: 4,
  reporter: "list",
  timeout: 20_000,
  use: { baseURL: web, actionTimeout: 5_000, channel: "chrome", screenshot: "only-on-failure" },
  projects: [
    { name: "main", testIgnore: "admin.spec.ts" },
    { name: "admin", testMatch: "admin.spec.ts", dependencies: ["main"] }, // changes the rules for everyone
  ],
  webServer: [
    { command: "../backend/.venv/bin/python -m tests.e2e_server", cwd: "../backend", url: "http://127.0.0.1:8001/api/v1/health" },
    { command: "npx vite build && npx vite preview --port 5174 --strictPort", url: web, env: { API_URL: "http://127.0.0.1:8001" } },
  ],
});
