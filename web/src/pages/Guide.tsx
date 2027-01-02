// How to react to a suspicious message, how the system decides, and which signs it looks for.
// Admins can switch signs on and off or change their weight here.

import { useMutation, useQueryClient } from "@tanstack/react-query";
import { useState } from "react";
import { api, type Level, ok, type Recommendation, type Rules } from "../api/client";
import { useRevisions, useRules } from "../api/queries";
import { LevelChip } from "../components/results";
import { Button, Card, cx, FIELD, Field, Loading, PageTitle, Problem, useToast } from "../components/ui";
import { useI18n, useText } from "../i18n";
import { dateTime } from "../lib/format";
import { useCan } from "../session";

// The same table as RECOMMENDATIONS in backend/messagesafe/decision.py
const TABLE: [Level, Recommendation, Recommendation][] = [
  ["low", "no_action", "verify_source"],
  ["uncertain", "review", "verify_source"],
  ["high", "caution", "caution_verify"],
  ["insufficient", "review", "verify_source"],
];

export function Guide() {
  const t = useText();
  return (
    <>
      <PageTitle title={t.guide.title} />
      <div className="grid grid-cols-1 items-start gap-4 lg:grid-cols-2">
        <Card title={t.guide.beforeTitle}>
          <ul className="space-y-3">
            {t.guide.before.map(([head, text]) => (
              <li key={head} className="border-l-2 border-brand pl-3">
                <p className="font-semibold">{head}</p>
                <p className="text-soft">{text}</p>
              </li>
            ))}
          </ul>
        </Card>
        <Card title={t.guide.decideTitle}>
          <p className="mb-3 text-soft">{t.guide.decideText}</p>
          <div className="overflow-x-auto">
            <table className="w-full">
              <thead className="bg-page text-left text-sm text-soft">
                <tr>
                  <th className="rounded-l-lg px-2 py-2 font-semibold sm:px-3">{t.result.spamScore}</th>
                  <th className="px-2 font-semibold sm:px-3">{t.guide.noSign}</th>
                  <th className="rounded-r-lg px-2 font-semibold sm:px-3">{t.guide.withSign}</th>
                </tr>
              </thead>
              <tbody>
                {TABLE.map(([level, without, withWarning]) => (
                  <tr key={level} className="border-b border-line">
                    <th scope="row" className="py-2.5 pr-1 text-left sm:px-3">
                      <LevelChip level={level} />
                    </th>
                    <td className="px-2 py-2 sm:px-3">{t.action[without]}</td>
                    <td className="px-2 py-2 sm:px-3">{t.action[withWarning]}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          <p className="mt-3 text-sm text-soft">{t.guide.neverFraud}</p>
        </Card>
      </div>
      <Signs />
    </>
  );
}

function Signs() {
  const t = useText();
  const rules = useRules();
  const canEdit = useCan("admin");
  const [editing, setEditing] = useState(false);
  return (
    <Card
      className="mt-4"
      title={t.guide.signsTitle}
      aside={canEdit && !editing && rules.data && <Button onClick={() => setEditing(true)}>{t.guide.edit}</Button>}
    >
      <Problem error={rules.error} retry={() => void rules.refetch()} />
      {rules.isPending && !rules.error && <Loading />}
      {rules.data && (
        <>
          <p className="mb-4 max-w-[75ch] text-soft">{t.guide.signsText(rules.data.warning_from, rules.data.version)}</p>
          {editing ? <Edit key={rules.data.version} rules={rules.data} onClose={() => setEditing(false)} /> : <List rules={rules.data} />}
          <Versions />
        </>
      )}
    </Card>
  );
}

function List({ rules }: { rules: Rules }) {
  const { code, t } = useI18n();
  return (
    <ul className="grid gap-x-8 gap-y-5 md:grid-cols-2">
      {rules.rules.map((rule) => (
        <li key={rule.id} className={cx(!rule.enabled && "opacity-60")}>
          <div className="flex items-baseline justify-between gap-3">
            <h3 className="font-semibold">{rule.title[code]}</h3>
            <span className="shrink-0 text-sm text-soft">{rule.enabled ? t.guide.points(rule.weight) : t.guide.off}</span>
          </div>
          <p className="text-soft">{rule.reason[code]}</p>
          <details className="mt-1 text-sm">
            <summary className="font-semibold text-brand">{t.guide.phrases}</summary>
            {(["en", "vi"] as const).map(
              (lang) =>
                rule.phrases[lang]?.length !== 0 && (
                  <ul key={lang} lang={lang} className="mt-1.5 flex flex-wrap gap-1.5">
                    {rule.phrases[lang]?.map((phrase) => (
                      <li key={phrase} className="rounded bg-page px-1.5 py-0.5">
                        {phrase}
                      </li>
                    ))}
                  </ul>
                ),
            )}
            <p className="mt-1.5 text-soft">{t.guide.phraseHelp}</p>
          </details>
        </li>
      ))}
    </ul>
  );
}

function Edit({ rules, onClose }: { rules: Rules; onClose: () => void }) {
  const { code, t } = useI18n();
  const toast = useToast();
  const cache = useQueryClient();
  const [values, setValues] = useState(() => Object.fromEntries(rules.rules.map((r) => [r.id, { enabled: r.enabled, weight: r.weight }])));
  const [note, setNote] = useState("");
  const save = useMutation({
    mutationFn: () => ok(api.PUT("/api/v1/rules", { body: { based_on: rules.version, rules: values, note } })),
    onSuccess: async (next) => {
      await cache.invalidateQueries({ queryKey: ["rules"] });
      void cache.invalidateQueries({ queryKey: ["samples"] });
      toast(t.guide.saved(next.version));
      onClose();
    },
  });
  return (
    <form
      onSubmit={(e) => {
        e.preventDefault();
        save.mutate();
      }}
      className="space-y-4"
    >
      <ul className="divide-y divide-line border-y border-line">
        {rules.rules.map((rule) => {
          const value = values[rule.id] ?? { enabled: true, weight: rule.weight };
          const change = (next: Partial<typeof value>) => setValues({ ...values, [rule.id]: { ...value, ...next } });
          return (
            <li key={rule.id} className="flex flex-wrap items-center gap-x-4 gap-y-1 py-2">
              <label className="flex min-w-60 flex-1 items-center gap-3">
                <input type="checkbox" className="size-4 accent-brand" checked={value.enabled} onChange={(e) => change({ enabled: e.target.checked })} />
                <span className={cx("font-medium", !value.enabled && "text-soft line-through")}>{rule.title[code]}</span>
              </label>
              <select
                aria-label={t.guide.weightOf(rule.title[code])}
                className="h-9 rounded-lg border border-line bg-white px-2"
                disabled={!value.enabled}
                value={value.weight}
                onChange={(e) => change({ weight: Number(e.target.value) })}
              >
                {[1, 2, 3].map((n) => (
                  <option key={n} value={n}>
                    {t.guide.points(n)} {n === rule.default_weight ? t.guide.original : ""}
                  </option>
                ))}
              </select>
            </li>
          );
        })}
      </ul>
      <Field label={t.guide.why}>
        <input className={`${FIELD} h-10`} value={note} onChange={(e) => setNote(e.target.value)} minLength={3} maxLength={200} required />
      </Field>
      <Problem error={save.error} />
      <div className="flex gap-2">
        <Button type="submit" kind="primary" busy={save.isPending}>
          {t.guide.save}
        </Button>
        <Button kind="quiet" onClick={onClose}>
          {t.common.cancel}
        </Button>
      </div>
    </form>
  );
}

function Versions() {
  const t = useText();
  const revisions = useRevisions();
  if (!revisions.data || revisions.data.length < 2) return null;
  return (
    <details className="mt-5 border-t border-line pt-3">
      <summary className="font-semibold text-brand">{t.guide.history(revisions.data.length)}</summary>
      <ul className="mt-2 space-y-1.5 text-sm">
        {revisions.data.map((r) => (
          <li key={r.version}>
            <span className="font-semibold">{r.version}</span>{" "}
            <span className="text-soft">
              {dateTime(r.created_at)}, {r.author ?? t.guide.system}: {r.note}
            </span>
          </li>
        ))}
      </ul>
    </details>
  );
}
