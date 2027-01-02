import { useMutation, useQueryClient } from "@tanstack/react-query";
import { Ban, Check, Trash2 } from "lucide-react";
import { useState } from "react";
import { api, ok } from "../api/client";
import { useCaseSummary, useCertificate, useDevices } from "../api/queries";
import { Button, Card, Confirm, Loading, PageTitle, Problem, useToast } from "../components/ui";
import { useText } from "../i18n";
import { certificateCode, dateTime } from "../lib/format";

export function Privacy() {
  const t = useText();
  return (
    <>
      <PageTitle title={t.privacy.title} />
      <div className="grid items-start gap-4 lg:grid-cols-2">
        <Card title={t.privacy.neverTitle}>
          <Facts facts={t.privacy.never} icon={<Ban className="mt-1 size-4 shrink-0 text-high" aria-hidden />} />
        </Card>
        <Card title={t.privacy.storedTitle}>
          <Facts facts={t.privacy.stored} icon={<Check className="mt-1 size-4 shrink-0 text-low" aria-hidden />} />
        </Card>
        <Devices />
        <div className="grid gap-4">
          <MyData />
          <AppConnection />
        </div>
      </div>
    </>
  );
}

function Facts({ facts, icon }: { facts: readonly string[]; icon: React.ReactNode }) {
  return (
    <ul className="space-y-2.5">
      {facts.map((fact) => (
        <li key={fact} className="flex gap-3">
          {icon}
          {fact}
        </li>
      ))}
    </ul>
  );
}

function Devices() {
  const t = useText();
  const devices = useDevices();
  const cache = useQueryClient();
  const signOut = useMutation({
    mutationFn: (session_id: string) => ok(api.DELETE("/api/v1/auth/sessions/{session_id}", { params: { path: { session_id } } })),
    onSuccess: () => cache.invalidateQueries({ queryKey: ["devices"] }),
  });
  return (
    <Card title={t.privacy.devicesTitle}>
      <p className="mb-3 text-soft">{t.privacy.devicesText}</p>
      <Problem error={devices.error ?? signOut.error} />
      {devices.isPending && <Loading />}
      <ul className="divide-y divide-line">
        {devices.data?.map((d) => (
          <li key={d.id} className="flex items-center justify-between gap-3 py-2.5">
            <div>
              <p className="font-medium">{(t.privacy.client as Record<string, string>)[d.client] ?? d.client}</p>
              <p className="text-sm text-soft">{t.privacy.since(dateTime(d.created_at))}</p>
            </div>
            {d.current ? (
              <span className="text-sm font-semibold text-low">{t.privacy.thisDevice}</span>
            ) : (
              <Button small busy={signOut.isPending && signOut.variables === d.id} onClick={() => signOut.mutate(d.id)}>
                {t.nav.signOut}
              </Button>
            )}
          </li>
        ))}
      </ul>
    </Card>
  );
}

/** The app cannot know the certificate of this computer, so the user compares the two codes once. */
function AppConnection() {
  const t = useText();
  const certificate = useCertificate().data;
  if (!certificate) return null;
  return (
    <Card title={t.privacy.appTitle}>
      <p className="text-soft">{t.privacy.appText}</p>
      <p className="mt-3 text-xl font-semibold tabular-nums">{certificateCode(certificate)}</p>
    </Card>
  );
}

function MyData() {
  const t = useText();
  const toast = useToast();
  const cache = useQueryClient();
  const summary = useCaseSummary();
  const [confirming, setConfirming] = useState(false);
  const remove = useMutation({
    mutationFn: () => ok(api.POST("/api/v1/reset")),
    onSuccess: async (deleted) => {
      setConfirming(false);
      await cache.invalidateQueries();
      toast(t.scan.resetDone(deleted.cases, deleted.runs));
    },
  });
  return (
    <Card title={t.privacy.dataTitle}>
      <p className="mb-4 text-soft">{t.privacy.dataText(summary.data?.total ?? 0)}</p>
      <Problem error={remove.error} />
      <Button kind="danger" icon={Trash2} onClick={() => setConfirming(true)}>
        {t.scan.resetAction}
      </Button>
      {confirming && (
        <Confirm title={t.scan.resetTitle} text={t.scan.resetText} action={t.scan.resetAction} busy={remove.isPending} onConfirm={() => remove.mutate()} onClose={() => setConfirming(false)} />
      )}
    </Card>
  );
}
