// What the person decides about a message. The system only recommends.

import { useMutation, useQueryClient } from "@tanstack/react-query";
import { useState } from "react";
import { Link } from "react-router";
import { api, type Decision, type ModelKey, ok } from "../api/client";
import { useText } from "../i18n";
import { Button, Choices, FIELD, Field, Problem, useToast } from "./ui";

export type Source = { text: string } | { sample_id: string } | { run_id: number; position: number };
type DecisionNote = { decision: Decision; note: string };

export function DecisionFields({ value, onChange }: { value: DecisionNote; onChange: (value: DecisionNote) => void }) {
  const t = useText();
  const options = (["pending", "safe", "spam", "checking"] as const).map((key) => [key, t.decision[key]] as const);
  return (
    <div className="space-y-3">
      <div>
        <p className="mb-1 text-sm font-medium text-soft">{t.save.decision}</p>
        <Choices twoColumns label={t.save.decision} value={value.decision} options={options} onChange={(decision) => onChange({ ...value, decision })} />
      </div>
      <Field label={t.save.note}>
        <textarea className={`${FIELD} py-2`} rows={2} maxLength={500} placeholder={t.save.notePlaceholder} value={value.note} onChange={(e) => onChange({ ...value, note: e.target.value })} />
      </Field>
    </div>
  );
}

export function SaveCase({ source, model, onClose }: { source: Source; model?: ModelKey; onClose: () => void }) {
  const t = useText();
  const toast = useToast();
  const cache = useQueryClient();
  const [value, setValue] = useState<DecisionNote>({ decision: "pending", note: "" });
  const save = useMutation({
    mutationFn: () => ok(api.POST("/api/v1/cases", { body: { ...source, model, decision: value.decision, note: value.note || null } })),
    onSuccess: (saved) => {
      void cache.invalidateQueries({ queryKey: ["cases"] });
      toast(
        <>
          {t.save.saved(saved.code)}{" "}
          <Link to={`/samples?tab=cases&case=${saved.id}`} className="ml-2 font-semibold underline">
            {t.save.open}
          </Link>
        </>,
      );
      onClose();
    },
  });
  return (
    <div className="space-y-3 border-t border-line pt-4">
      <DecisionFields value={value} onChange={setValue} />
      <p className="text-sm text-soft">{t.save.masked}</p>
      <Problem error={save.error} />
      <div className="flex gap-2">
        <Button kind="primary" busy={save.isPending} onClick={() => save.mutate()}>
          {t.save.action}
        </Button>
        <Button kind="quiet" onClick={onClose}>
          {t.common.cancel}
        </Button>
      </div>
    </div>
  );
}
