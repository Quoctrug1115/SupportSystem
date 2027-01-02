// Everything the pages read from the API.

import { keepPreviousData, useQuery } from "@tanstack/react-query";
import type { paths } from "./schema";
import { api, ok } from "./client";

type Query<P extends keyof paths> = paths[P] extends { get: { parameters: { query?: infer Q } } } ? Q : never;

/** SHA-256 of the certificate for https. Only the web server in Docker has one, `make dev` does not. */
export const useCertificate = () =>
  useQuery({
    queryKey: ["certificate"],
    queryFn: async () => {
      const answer = await fetch("/certificate.json");
      return answer.headers.get("Content-Type")?.includes("json") ? ((await answer.json()) as { sha256: string }).sha256 : null;
    },
  });

export const useSamples = () => useQuery({ queryKey: ["samples"], queryFn: () => ok(api.GET("/api/v1/samples")) });

export const useSampleAnalysis = (sampleId: string | null, model?: "nb" | "logreg" | "svm") =>
  useQuery({
    queryKey: ["samples", sampleId, model],
    queryFn: () => ok(api.POST("/api/v1/analyze", { body: { sample_id: sampleId, model } })),
    enabled: sampleId !== null,
    placeholderData: keepPreviousData,
  });

export const useCases = (query: Query<"/api/v1/cases">) =>
  useQuery({ queryKey: ["cases", "list", query], queryFn: () => ok(api.GET("/api/v1/cases", { params: { query } })), placeholderData: keepPreviousData });

export const useCaseSummary = () => useQuery({ queryKey: ["cases", "summary"], queryFn: () => ok(api.GET("/api/v1/cases/summary")) });

export const useCase = (id: number | null) =>
  useQuery({
    queryKey: ["cases", "one", id],
    queryFn: () => ok(api.GET("/api/v1/cases/{case_id}", { params: { path: { case_id: id ?? 0 } } })),
    enabled: id !== null,
  });

export const useRuns = (owner: "all" | "me" | "demo" = "all") =>
  useQuery({ queryKey: ["runs", "list", owner], queryFn: () => ok(api.GET("/api/v1/runs", { params: { query: { owner, page_size: 50 } } })) });

export const useRun = (id: number | null) =>
  useQuery({
    queryKey: ["runs", id],
    queryFn: () => ok(api.GET("/api/v1/runs/{run_id}", { params: { path: { run_id: id ?? 0 } } })),
    enabled: id !== null,
    placeholderData: keepPreviousData,
  });

/** All messages of a run. A run has at most 1,000. */
export const useRunItems = (id: number | null) =>
  useQuery({
    queryKey: ["runs", id, "items"],
    queryFn: () => ok(api.GET("/api/v1/runs/{run_id}/items", { params: { path: { run_id: id ?? 0 }, query: { page_size: 1000 } } })),
    enabled: id !== null,
    staleTime: Infinity, // a stored run never changes
    placeholderData: keepPreviousData,
  });

export const useRunItem = (id: number | null, position: number | null) =>
  useQuery({
    queryKey: ["runs", id, "items", position],
    queryFn: () => ok(api.GET("/api/v1/runs/{run_id}/items/{position}", { params: { path: { run_id: id ?? 0, position: position ?? 0 } } })),
    enabled: id !== null && position !== null,
    staleTime: Infinity,
    placeholderData: keepPreviousData,
  });

export const useComparison = (a: number | null, b: number | null) =>
  useQuery({
    queryKey: ["runs", "compare", a, b],
    queryFn: () => ok(api.GET("/api/v1/runs/compare", { params: { query: { a: a ?? 0, b: b ?? 0 } } })),
    enabled: a !== null && b !== null,
    placeholderData: keepPreviousData,
  });

export const useLab = () => useQuery({ queryKey: ["lab"], queryFn: () => ok(api.GET("/api/v1/models/current")), staleTime: Infinity });

export const useRules = () => useQuery({ queryKey: ["rules"], queryFn: () => ok(api.GET("/api/v1/rules")) });

export const useRevisions = () => useQuery({ queryKey: ["rules", "revisions"], queryFn: () => ok(api.GET("/api/v1/rules/revisions")) });

export const useAudit = (query: Query<"/api/v1/audit">) =>
  useQuery({ queryKey: ["audit", query], queryFn: () => ok(api.GET("/api/v1/audit", { params: { query } })), placeholderData: keepPreviousData });

export const useDevices = () => useQuery({ queryKey: ["devices"], queryFn: () => ok(api.GET("/api/v1/auth/sessions")) });
