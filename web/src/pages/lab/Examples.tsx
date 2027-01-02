// Made-up messages that show how the rules work. There is deliberately no accuracy on this page.

import type { Sample } from "../../api/client";
import { useSampleAnalysis, useSamples } from "../../api/queries";
import { MessageText } from "../../components/MessageText";
import { Action, WarningChip } from "../../components/results";
import { Card, Loading, Problem } from "../../components/ui";
import { useI18n, useText } from "../../i18n";

export function Examples() {
  const t = useText();
  const samples = useSamples();
  if (samples.error) return <Problem error={samples.error} retry={() => void samples.refetch()} />;
  if (!samples.data) return <Loading />;
  return (
    <>
      <p className="mb-4 max-w-[75ch] rounded-lg bg-unsure-tint px-4 py-3 text-unsure">{t.examples.notice}</p>
      <div className="grid grid-cols-1 items-start gap-4 md:grid-cols-2">
        {samples.data
          .filter((s) => s.source === "made_up")
          .map((s) => (
            <Example key={s.id} sample={s} />
          ))}
      </div>
    </>
  );
}

function Example({ sample }: { sample: Sample }) {
  const { code, t } = useI18n();
  const analysis = useSampleAnalysis(sample.id).data;
  return (
    <Card title={sample.title} aside={sample.warned ? <WarningChip warned /> : <span className="text-sm text-soft">{t.result.noWarningLong}</span>}>
      {analysis && <MessageText analysis={analysis} />}
      {sample.translation && <p className="mt-2 text-sm text-soft">{t.samples.translation(sample.translation)}</p>}
      <ul className="mt-3 space-y-1">
        {analysis?.warnings.signs.map((sign) => (
          <li key={sign.id} className="flex items-baseline justify-between gap-3">
            <span className="font-medium">{sign.title[code]}</span>
            <span className="shrink-0 text-sm text-soft">{t.guide.points(sign.weight)}</span>
          </li>
        ))}
        {analysis?.warnings.signs.length === 0 && <li className="text-soft">{t.result.noSigns}</li>}
      </ul>
      <p className="mt-3 border-t border-line pt-3 text-sm text-soft">
        {t.examples.recommended} <Action id={sample.recommendation} />
      </p>
    </Card>
  );
}
