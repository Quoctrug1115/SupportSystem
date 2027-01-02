import { useState } from "react";
import { useAudit } from "../api/queries";
import { Card, Empty, Loading, PageTitle, Pager, Problem, Select } from "../components/ui";
import { useText } from "../i18n";
import { dateTime } from "../lib/format";

const PAGE_SIZE = 20;
const USERS = ["viewer", "analyst", "admin"] as const;

export function Audit() {
  const t = useText();
  const actions = Object.keys(t.auditAction) as (keyof typeof t.auditAction)[];
  const [action, setAction] = useState<(typeof actions)[number] | "all">("all");
  const [username, setUsername] = useState<(typeof USERS)[number] | "all">("all");
  const [page, setPage] = useState(1);
  const log = useAudit({ action: action === "all" ? undefined : action, username: username === "all" ? undefined : username, page, page_size: PAGE_SIZE });
  return (
    <>
      <PageTitle title={t.audit.title} />
      <Card
        title={t.audit.recent}
        aside={
          <div className="flex flex-wrap gap-2">
            <Select label={t.audit.user} hideLabel value={username} options={[["all", t.audit.allUsers], ...USERS.map((u) => [u, t.role[u]] as const)]} onChange={(next) => { setUsername(next); setPage(1); }} />
            <Select label={t.audit.action} hideLabel value={action} options={[["all", t.audit.allActions], ...actions.map((a) => [a, t.auditAction[a]] as const)]} onChange={(next) => { setAction(next); setPage(1); }} />
          </div>
        }
      >
        <p className="mb-3 max-w-[70ch] text-soft">{t.audit.text}</p>
        <Problem error={log.error} retry={() => void log.refetch()} />
        {log.isPending && !log.error && <Loading />}
        {log.data?.total === 0 && <Empty>{t.scan.noMatch}</Empty>}
        {log.data && log.data.total > 0 && (
          <div className="-mx-4 overflow-x-auto sm:mx-0">
            <table className="w-full min-w-[40rem]">
              <thead className="bg-page text-left text-sm text-soft">
                <tr>
                  {[t.audit.time, t.audit.user, t.audit.action, t.audit.target, t.audit.details].map((name) => (
                    <th key={name} className="px-3 py-2 font-semibold first:rounded-l-lg last:rounded-r-lg">{name}</th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {log.data.items.map((entry) => (
                  <tr key={entry.id} className="border-b border-line">
                    <td className="px-3 py-2 whitespace-nowrap text-soft tabular-nums">{dateTime(entry.at)}</td>
                    <td className="px-3">{entry.username ?? t.audit.unknown}</td>
                    <td className="px-3 font-medium whitespace-nowrap">{(t.auditAction as Record<string, string>)[entry.action] ?? entry.action}</td>
                    <td className="px-3 whitespace-nowrap">{entry.target ?? "—"}</td>
                    <td className="px-3 text-sm text-soft">{Object.entries(entry.detail).map(([key, value]) => `${key.replaceAll("_", " ")}: ${value}`).join(", ")}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
        {log.data && <Pager page={page} pageSize={PAGE_SIZE} total={log.data.total} onPage={setPage} />}
      </Card>
    </>
  );
}
