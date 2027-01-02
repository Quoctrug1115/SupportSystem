/// The full result for one message: recommendation, marked text, spam score, warning signs, advice.
library;

import 'dart:math';

import 'package:flutter/material.dart';

import '../api/models.dart';
import '../texts.dart';
import '../theme.dart';
import 'common.dart';

const shownPhrases = 6;

/// A piece of the message, and what was found in it.
typedef Piece = ({String text, bool spam, bool sign});

/// Cut the message wherever a marked part starts or ends, because marked parts may overlap.
List<Piece> splitText(Analysis analysis) {
  final text = analysis.text ?? '';
  final spam = [
    // In a message with a low score there is nothing to point out.
    if (analysis.level != Level.low)
      for (final phrase in analysis.phrases.take(shownPhrases))
        if (phrase.weight > 0) ...phrase.spans,
  ];
  final signs = [for (final sign in analysis.signs) ...sign.spans];
  final cuts = {0, text.length, for (final span in [...spam, ...signs]) ...[span.start, span.end]}.toList()..sort();
  bool covered(List<Span> spans, int at) => spans.any((span) => span.start <= at && at < span.end);
  return [
    for (var i = 0; i + 1 < cuts.length; i++) (text: text.substring(cuts[i], cuts[i + 1]), spam: covered(spam, cuts[i]), sign: covered(signs, cuts[i])),
  ];
}

class AnalysisView extends StatelessWidget {
  const AnalysisView(this.analysis, {this.runCode, super.key});
  final Analysis analysis;
  final String? runCode;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        _Recommendation(analysis),
        MessageBubble(analysis),
        _SpamScore(analysis),
        _WarningSigns(analysis),
        Section(title: t.whatToDo, children: [for (final line in analysis.advice(context.language)) Bullet(line)]),
        _Evidence(analysis, runCode),
      ],
    );
  }
}

class Bullet extends StatelessWidget {
  const Bullet(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(padding: EdgeInsets.fromLTRB(2, 8, 10, 0), child: CircleAvatar(radius: 2.5, backgroundColor: AppColors.brand)),
        Expanded(child: Text(text)),
      ],
    ),
  );
}

class _Recommendation extends StatelessWidget {
  const _Recommendation(this.analysis);
  final Analysis analysis;

  @override
  Widget build(BuildContext context) {
    final (color, tint, icon) = switch (analysis.recommendation) {
      Recommendation.noAction => (AppColors.low, AppColors.lowTint, Icons.check_circle_outline),
      Recommendation.review => (AppColors.unsure, AppColors.unsureTint, Icons.warning_amber),
      Recommendation.caution => (AppColors.high, AppColors.highTint, Icons.report_outlined),
      Recommendation.verifySource || Recommendation.cautionVerify => (AppColors.high, AppColors.highTint, Icons.gpp_maybe_outlined),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(10)),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(analysis.recommendationTitle[context.language], style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: color))),
        ],
      ),
    );
  }
}

/// The message with the evidence marked on the exact words.
class MessageBubble extends StatelessWidget {
  const MessageBubble(this.analysis, {super.key});
  final Analysis analysis;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final style = Theme.of(context).textTheme;
    if (analysis.text == null) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.noneTint, borderRadius: BorderRadius.circular(10)),
        child: Text(t.textCleared, style: const TextStyle(color: AppColors.none)),
      );
    }
    final pieces = splitText(analysis);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppColors.line),
            borderRadius: const BorderRadius.only(topLeft: Radius.circular(18), topRight: Radius.circular(18), bottomRight: Radius.circular(18), bottomLeft: Radius.circular(4)),
          ),
          child: Text.rich(
            TextSpan(
              children: [
                for (final piece in pieces)
                  TextSpan(
                    text: piece.text,
                    style: TextStyle(
                      backgroundColor: piece.spam ? AppColors.spamTint : null,
                      decoration: piece.sign ? TextDecoration.underline : null,
                      decorationColor: AppColors.high,
                      decorationThickness: 2.5,
                    ),
                  ),
              ],
            ),
            style: style.bodyLarge?.copyWith(height: 1.6),
          ),
        ),
        if (pieces.any((piece) => piece.spam || piece.sign))
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 2),
            child: Wrap(
              spacing: 18,
              children: [
                if (pieces.any((piece) => piece.spam)) LegendItem(t.legendSpam, mark: Container(width: 16, height: 12, color: AppColors.spamTint)),
                if (pieces.any((piece) => piece.sign)) LegendItem(t.legendSign, mark: Container(width: 16, height: 2.5, color: AppColors.high)),
              ],
            ),
          ),
      ],
    );
  }
}

class LegendItem extends StatelessWidget {
  const LegendItem(this.text, {required this.mark, super.key});
  final String text;
  final Widget mark;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [mark, const SizedBox(width: 6), Flexible(child: Text(text, style: Theme.of(context).textTheme.bodySmall))]);
}

class _SpamScore extends StatelessWidget {
  const _SpamScore(this.analysis);
  final Analysis analysis;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final style = Theme.of(context).textTheme;
    final score = analysis.score;
    final phrases = analysis.phrases.take(shownPhrases).toList();
    final strongest = phrases.fold(0.001, (most, phrase) => max(most, phrase.weight.abs()));
    return Section(
      title: t.spamScore,
      aside: Tag.level(analysis.level, t),
      children: [
        Text.rich(
          TextSpan(
            text: score == null ? '—' : '$score',
            style: TextStyle(fontSize: 38, height: 1.1, fontWeight: FontWeight.w700, color: score == null ? AppColors.none : AppColors.ink),
            children: [if (score != null) const TextSpan(text: ' / 100', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.soft))],
          ),
        ),
        const SizedBox(height: 10),
        if (score == null) Text(t.whyInsufficient(analysis.whyInsufficient)) else ScoreBar(score: score, low: analysis.low, high: analysis.high, color: analysis.level.color),
        const SizedBox(height: 6),
        Text(t.notVerdict, style: style.bodySmall),
        if (phrases.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(t.influences, style: style.titleSmall),
          const SizedBox(height: 4),
          for (final phrase in phrases) _Influence(phrase, strongest),
          Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              width: _Influence.barWidth,
              // Large text gets smaller here, because both words have to stay under their side of the bars.
              child: FittedBox(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: _Influence.barWidth),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    spacing: 8,
                    children: [Text(t.towardsNormal, style: style.bodySmall), Text(t.towardsSpam, style: style.bodySmall)],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// The score on a line from 0 to 100, with marks where "low" ends and "high" starts.
class ScoreBar extends StatelessWidget {
  const ScoreBar({required this.score, required this.low, required this.high, required this.color, super.key});
  final int score;
  final double low;
  final double high;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ticks = {low, high};
    return Semantics(
      label: context.t.scoreMeaning(score, (100 * low).round(), (100 * high).round()),
      excludeSemantics: true,
      child: SizedBox(
        height: 36,
        child: LayoutBuilder(
          builder: (context, box) => Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(left: 0, right: 0, top: 4, height: 10, child: DecoratedBox(decoration: BoxDecoration(color: AppColors.noneTint, borderRadius: BorderRadius.circular(5)))),
              Positioned(left: 0, width: box.maxWidth * score / 100, top: 4, height: 10, child: DecoratedBox(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(5)))),
              for (final tick in ticks) ...[
                Positioned(left: box.maxWidth * tick - 2.5, top: 0, width: 5, height: 18, child: const DecoratedBox(decoration: BoxDecoration(color: AppColors.ink, border: Border.symmetric(vertical: BorderSide(color: Colors.white, width: 1.5))))),
                Positioned(left: box.maxWidth * tick - 20, top: 19, width: 40, child: Text('${(100 * tick).round()}', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// How much one phrase pushed the score, to the left for normal and to the right for spam.
class _Influence extends StatelessWidget {
  const _Influence(this.phrase, this.strongest);
  static const barWidth = 130.0;
  final Phrase phrase;
  final double strongest;

  @override
  Widget build(BuildContext context) {
    final spam = phrase.weight > 0;
    final length = barWidth / 2 * phrase.weight.abs() / strongest;
    return Semantics(
      label: context.t.influence(phrase.text, spam),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(phrase.text, maxLines: 1, overflow: TextOverflow.ellipsis)),
            SizedBox(
              width: barWidth,
              height: 16,
              child: Stack(
                children: [
                  const Positioned(left: barWidth / 2, top: 0, bottom: 0, width: 1, child: ColoredBox(color: AppColors.line)),
                  Positioned(
                    left: spam ? barWidth / 2 : barWidth / 2 - length,
                    top: 3,
                    bottom: 3,
                    width: length,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: spam ? AppColors.spam : AppColors.normal,
                        borderRadius: BorderRadius.horizontal(left: Radius.circular(spam ? 0 : 4), right: Radius.circular(spam ? 4 : 0)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WarningSigns extends StatelessWidget {
  const _WarningSigns(this.analysis);
  final Analysis analysis;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final style = Theme.of(context).textTheme;
    final text = analysis.text;
    return Section(
      title: t.warningSigns,
      aside: analysis.warned ? Tag.warning(t) : null,
      children: [
        if (analysis.signs.isEmpty) Text(t.noSigns, style: const TextStyle(color: AppColors.soft)) else Text(t.points(analysis.points, analysis.warningFrom), style: style.bodySmall),
        for (final sign in analysis.signs)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.only(left: 12),
            decoration: const BoxDecoration(border: Border(left: BorderSide(color: AppColors.high, width: 2.5))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(sign.title[context.language], style: style.titleSmall),
                if (text != null && sign.spans.isNotEmpty)
                  Text(sign.spans.map((span) => '“${text.substring(span.start, span.end)}”').join(', '), style: const TextStyle(fontSize: 13.5, color: AppColors.high)),
                Text(sign.reason[context.language], style: style.bodySmall),
              ],
            ),
          ),
        if (analysis.signs.isNotEmpty && !analysis.warned) Padding(padding: const EdgeInsets.only(top: 10), child: Text(t.belowWarning, style: style.bodySmall)),
      ],
    );
  }
}

/// Facts about the result. The same versions and run ID as in the web app.
class _Evidence extends StatelessWidget {
  const _Evidence(this.analysis, this.runCode);
  final Analysis analysis;
  final String? runCode;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final versions = analysis.versions;
    return Section(
      title: t.evidence,
      children: [
        FactRow(t.messageLanguage, t.languageName(analysis.language)),
        FactRow(t.targetLabel, t.spamNotFraud),
        for (final MapEntry(:key, :value) in analysis.scores.entries) FactRow(t.model(key), '$value', strong: key == versions.model),
        FactRow(t.modelVersion, '${t.model(versions.model)} ${versions.modelVersion}'),
        FactRow(t.rulesVersion, versions.rules),
        if (runCode != null) FactRow(t.runId, runCode!),
      ],
    );
  }
}

class FactRow extends StatelessWidget {
  const FactRow(this.name, this.value, {this.strong = false, super.key});
  final String name;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween, // the value goes to the next line when it does not fit next to the name
        spacing: 12,
        children: [
          Text(name, style: TextStyle(color: strong ? AppColors.ink : AppColors.soft, fontWeight: strong ? FontWeight.w600 : null)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    ),
  );
}
