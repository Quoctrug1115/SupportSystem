import "@fontsource/be-vietnam-pro/400.css";
import "@fontsource/be-vietnam-pro/500.css";
import "@fontsource/be-vietnam-pro/600.css";
import "@fontsource/be-vietnam-pro/700.css";
import "./index.css";

import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { StrictMode } from "react";
import { createRoot } from "react-dom/client";
import { BrowserRouter } from "react-router";
import { ApiError } from "./api/client";
import { App } from "./App";
import { ToastProvider } from "./components/ui";
import { LanguageProvider } from "./i18n";
import { SessionProvider } from "./session";

const cache = new QueryClient({
  defaultOptions: {
    queries: {
      staleTime: 10_000,
      // Trying again only helps when the server could not be reached.
      retry: (count, error) => count < 2 && error instanceof ApiError && error.code === "offline",
      networkMode: "always", // the API runs on this computer or the local network, so "no internet" does not matter
    },
    mutations: { networkMode: "always" },
  },
});

createRoot(document.getElementById("root") as HTMLElement).render(
  <StrictMode>
    <QueryClientProvider client={cache}>
      <LanguageProvider>
        <SessionProvider>
          <BrowserRouter>
            <ToastProvider>
              <App />
            </ToastProvider>
          </BrowserRouter>
        </SessionProvider>
      </LanguageProvider>
    </QueryClientProvider>
  </StrictMode>,
);
