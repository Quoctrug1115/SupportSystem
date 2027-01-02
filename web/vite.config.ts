import tailwindcss from "@tailwindcss/vite";
import react from "@vitejs/plugin-react";
import { defineConfig } from "vitest/config";
import headers from "./headers.json" with { type: "json" };

const api = process.env.API_URL ?? "http://127.0.0.1:8000";

export default defineConfig({
  plugins: [react(), tailwindcss()],
  // The browser only talks to this address, and requests for the API are passed on.
  server: { port: 5173, strictPort: true, proxy: { "/api": api, "/docs": api } },
  preview: { headers }, // the browser tests run with the same headers as the real servers
  build: { chunkSizeWarningLimit: 700 },
  test: { environment: "jsdom", include: ["src/**/*.test.{ts,tsx}"] },
});
