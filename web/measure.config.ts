import { defineConfig } from "@playwright/test";
import tests from "./playwright.config";

// Uses the servers of the browser tests, but nothing else may run at the same time.
export default defineConfig({ ...tests, testDir: "measure", workers: 1, timeout: 180_000, projects: undefined });
