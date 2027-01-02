/// Play a run message by message, try other settings on the same messages, and keep what was learned.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/client.dart';
import '../api/endpoints.dart';
import '../api/models.dart';
import '../texts.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/timeline.dart';
import 'home.dart';

class ReplayScreen extends StatefulWidget {
  const ReplayScreen({super.key});

  @override
  State<ReplayScreen> createState() => _ReplayScreenState();
}

class _ReplayScreenState extends State<ReplayScreen> {
  int? _runId; // null is the demo run
  Comparison? _comparison;
  int _runsVersion = 0;
  final _comparisonKey = GlobalKey();

  Future<({List<Run> runs, Run run, List<RunItem> items})> _load() async {
    final api = context.read<Api>();
    final (runs, demo) = await (api.runs(), api.demoRun()).wait;
    final all = [demo, ...runs.where((run) => run.id != demo.id)];
    final run = all.firstWhere((run) => run.id == _runId, orElse: () => demo);
    return (runs: all, run: run, items: await api.runItems(run.id));
  }

  Future<void> _runAgain(Run before, RunSettings settings) async {
    final api = context.read<Api>();
    final after = await api.startRun(settings, parent: before.id);
    final comparison = await api.compare(before.id, after.id);
    if (!mounted) return;
    setState(() {
      _comparison = comparison;
      _runId = after.id;
      _runsVersion++;
    });
    await Future<void>.delayed(const Duration(milliseconds: 400)); // wait until the new run is on the screen
    final target = _comparisonKey.currentContext;
    if (target != null && target.mounted) await Scrollable.ensureVisible(target, duration: const Duration(milliseconds: 300));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final style = Theme.of(context).textTheme;
    final canRun = context.select((Api api) => api.user?.role.can(Role.analyst) ?? false);
    return Load(
      reloadOn: (_runId, _runsVersion),
      load: _load,
      builder: (context, data) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Semantics(header: true, child: Text(t.replay, style: style.headlineSmall)),
            Picker<int>(
              key: ValueKey(data.run.id),
              label: t.run,
              value: data.run.id,
              options: {for (final run in data.runs) run.id: t.runName(run.code, run.owner)},
              fillColor: Colors.white,
              onChanged: (id) => setState(() {
                _runId = id;
                _comparison = null;
              }),
            ),
            _Player(key: ValueKey(('player', data.run.id)), run: data.run, items: data.items),
            if (_comparison case final comparison? when comparison.after.id == data.run.id) _ComparisonCard(comparison, key: _comparisonKey),
            _Settings(key: ValueKey(('settings', data.run.id)), run: data.run, enabled: canRun, onRun: (settings) => _runAgain(data.run, settings)),
          ],
        ),
      ),
    );
  }
}

// --- Player ---

class _Player extends StatefulWidget {
  const _Player({required this.run, required this.items, super.key});
  final Run run;
  final List<RunItem> items;

  @override
  State<_Player> createState() => _PlayerState();
}

class _PlayerState extends State<_Player> {
  static const _length = Duration(seconds: 20);
  static const _tick = Duration(milliseconds: 100);

  late final int _end = widget.items.isEmpty ? 0 : widget.items.last.atSeconds;
  late double _now = _end.toDouble();
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggle() => setState(() {
    if (_timer != null) return _stop();
    if (_now >= _end) _now = 0;
    _timer = Timer.periodic(_tick, (_) => setState(() {
      _now += _end * _tick.inMilliseconds / _length.inMilliseconds;
      if (_now >= _end) {
        _now = _end.toDouble();
        _stop();
      }
    }));
  });

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final style = Theme.of(context).textTheme;
    final run = widget.run;
    final shown = widget.items.where((item) => item.atSeconds <= _now).length;
    final arrived = widget.items.take(shown).toList();
    int count(bool Function(RunItem) test) => arrived.where(test).length;
    final numbers = [
      (shown, t.messages),
      (count((item) => item.level == Level.high), t.spamSignals),
      (count((item) => item.needsReview), t.needsReview),
      (count((item) => item.warned), t.scamWarnings),
    ];
    return Section(
      title: t.timeline,
      children: [
        Row(
          children: [
            IconButton.filled(onPressed: _toggle, tooltip: _timer == null ? t.play : t.pause, icon: Icon(_timer == null ? Icons.play_arrow : Icons.pause)),
            Expanded(
              child: Slider(
                value: _now.clamp(0, _end.toDouble()),
                max: _end.toDouble(),
                semanticFormatterCallback: (value) => t.simulatedTime(_clock(value)),
                onChanged: (value) => setState(() {
                  _stop();
                  _now = value;
                }),
              ),
            ),
          ],
        ),
        Text(t.simulatedTime(_clock(_now)), style: style.bodySmall),
        const SizedBox(height: 10),
        NumberTiles(
          names: [for (final (_, name) in numbers) name],
          spacing: 12,
          tile: (i) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [Text('${numbers[i].$1}', style: style.titleLarge), Text(numbers[i].$2, style: style.bodySmall)],
          ),
        ),
        const SizedBox(height: 14),
        Timeline(
          items: widget.items,
          shown: shown,
          hours: (_end / 3600).ceil(),
          settings: run.settings,
          onTap: (item) => openRunItem(context, run, position: item.position, messageId: item.messageId, label: item.label),
        ),
        const SizedBox(height: 14),
        Text(t.newest, style: style.titleSmall),
        const SizedBox(height: 6),
        if (arrived.isEmpty) Text(t.nothingYet, style: style.bodySmall) else RowBox(children: [for (final item in arrived.reversed.take(3)) RunItemRow(item, run: run)]),
        const SizedBox(height: 12),
        Text(
          t.runFacts(t.model(run.settings.model), _percent(run.settings.low), _percent(run.settings.high), run.settings.seed, run.versions.modelVersion, run.versions.rules),
          style: style.bodySmall,
        ),
        if (run.mine) _Note(run) else if (run.note.isNotEmpty) Text(run.note, style: style.bodySmall),
      ],
    );
  }
}

String _clock(double seconds) {
  String two(int n) => '$n'.padLeft(2, '0');
  final s = seconds.round();
  return '${s ~/ 3600}:${two(s ~/ 60 % 60)}:${two(s % 60)}';
}

int _percent(double value) => (100 * value).round();

class _Note extends StatefulWidget {
  const _Note(this.run);
  final Run run;

  @override
  State<_Note> createState() => _NoteState();
}

class _NoteState extends State<_Note> {
  late final _text = TextEditingController(text: widget.run.note)..addListener(() => setState(() {}));
  late String _saved = widget.run.note;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final api = context.read<Api>();
    final note = _text.text.trim();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          FieldBox(
            child: TextField(
              controller: _text,
              maxLength: 500,
              minLines: 1,
              maxLines: 4,
              scrollPadding: const EdgeInsets.only(bottom: 90), // keeps the button above the keyboard
              decoration: InputDecoration(labelText: t.runNote, hintText: t.runNoteHint, counterText: '', semanticCounterText: ''),
            ),
          ),
          WorkButton(
            label: t.saveNote,
            primary: false,
            onPressed: note == _saved
                ? null
                : () async {
                    await api.saveRunNote(widget.run.id, note);
                    if (!context.mounted) return;
                    setState(() => _saved = note);
                    say(context, t.noteSaved(widget.run.code));
                  },
          ),
        ],
      ),
    );
  }
}

// --- Other settings ---

class _Settings extends StatefulWidget {
  const _Settings({required this.run, required this.enabled, required this.onRun, super.key});
  final Run run;
  final bool enabled;
  final Future<void> Function(RunSettings) onRun;

  @override
  State<_Settings> createState() => _SettingsState();
}

class _SettingsState extends State<_Settings> {
  late RunSettings _draft = widget.run.settings;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final style = Theme.of(context).textTheme;
    final (low, high) = (_percent(_draft.low), _percent(_draft.high));
    return Section(
      title: t.tryOther,
      children: [
        Text(widget.enabled ? t.sameMessages : t.needsAnalyst, style: style.bodySmall),
        const SizedBox(height: 14),
        Picker<ModelKey>(
          label: t.modelName,
          value: _draft.model,
          options: {for (final model in ModelKey.values) model: t.model(model)},
          onChanged: widget.enabled ? (model) => setState(() => _draft = _draft.change(model: model)) : null,
        ),
        const SizedBox(height: 14),
        Text(t.thresholds(low, high), style: style.titleSmall),
        RangeSlider(
          max: 100,
          divisions: 100,
          values: RangeValues(low.toDouble(), high.toDouble()),
          labels: RangeLabels('$low', '$high'),
          onChanged: widget.enabled ? (range) => setState(() => _draft = _draft.change(low: range.start.round() / 100, high: range.end.round() / 100)) : null,
        ),
        const SizedBox(height: 6),
        SizedBox(
          width: double.infinity,
          child: WorkButton(label: t.runAgain, icon: Icons.play_arrow, onPressed: widget.enabled && !_draft.sameAs(widget.run.settings) ? () => widget.onRun(_draft) : null),
        ),
      ],
    );
  }
}

// --- What changed ---

class _ComparisonCard extends StatefulWidget {
  const _ComparisonCard(this.comparison, {super.key});
  final Comparison comparison;

  @override
  State<_ComparisonCard> createState() => _ComparisonCardState();
}

class _ComparisonCardState extends State<_ComparisonCard> {
  static const _few = 5;
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final style = Theme.of(context).textTheme;
    final Comparison(:before, :after, :differences) = widget.comparison;
    final (a, b) = (before.summary, after.summary);
    // The last value says whether more is better (1), worse (-1) or neither (0).
    final rows = <(String, num, num, int)>[
      (t.spamCaught, a.spamCaught, b.spamCaught, 1),
      (t.missedSpam, a.missedSpam, b.missedSpam, -1),
      (t.falseAlarms, a.falseAlarms, b.falseAlarms, -1),
      (t.toReview, a.needsReview, b.needsReview, -1),
      (t.scamWarnings, a.scamWarnings, b.scamWarnings, 0),
      (t.costPerMessage, widget.comparison.costBefore, widget.comparison.costAfter, -1),
    ];
    String number(num value) => value is int ? '$value' : value.toStringAsFixed(3);
    // A column has no space for very large text, so a number gets smaller instead of being cut in two.
    Widget cell(String text, {TextStyle? style}) => Padding(
      padding: const EdgeInsets.fromLTRB(6, 7, 0, 7),
      child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text(text, style: style)),
    );
    Widget name(String text, {TextStyle? style}) => MediaQuery.withClampedTextScaling(maxScaleFactor: 1.5, child: Text(text, style: style));
    return Section(
      title: t.compared(after.code, before.code),
      children: [
        Table(
          columnWidths: const {0: FlexColumnWidth(1.7), 1: FlexColumnWidth(), 2: FlexColumnWidth(), 3: FlexColumnWidth()},
          border: const TableBorder(horizontalInside: BorderSide(color: AppColors.line)),
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            TableRow(children: [const SizedBox.shrink(), cell(before.code, style: style.bodySmall), cell(after.code, style: style.bodySmall), cell(t.difference, style: style.bodySmall)]),
            for (final (measure, was, now, better) in rows)
              TableRow(
                children: [
                  name(measure),
                  cell(number(was)),
                  cell(number(now)),
                  cell(_signed(now - was), style: TextStyle(fontWeight: FontWeight.w600, color: switch ((now - was) * better) { > 0 => AppColors.low, < 0 => AppColors.high, _ => AppColors.ink })),
                ],
              ),
            TableRow(
              children: [
                name(t.rulesVersion, style: style.bodySmall),
                cell(before.versions.rules, style: style.bodySmall),
                cell(after.versions.rules, style: style.bodySmall),
                const SizedBox.shrink(),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(t.changedMessages(differences.length), style: style.titleSmall),
        const SizedBox(height: 6),
        if (differences.isEmpty)
          Text(t.nothingChanged, style: style.bodySmall)
        else
          RowBox(
            children: [
              for (final difference in _showAll ? differences : differences.take(_few))
                InkWell(
                  onTap: () => openRunItem(context, after, position: difference.position, messageId: difference.messageId, label: difference.label),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 6,
                      children: [
                        Text.rich(TextSpan(text: difference.messageId, style: style.titleSmall, children: [TextSpan(text: '  ${t.label(difference.label)}', style: style.bodySmall)])),
                        Wrap(
                          spacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Tag.level(difference.before.level, t, score: difference.before.score),
                            const Icon(Icons.arrow_forward, size: 16, color: AppColors.soft),
                            Tag.level(difference.after.level, t, score: difference.after.score),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        if (!_showAll && differences.length > _few) TextButton(onPressed: () => setState(() => _showAll = true), child: Text(t.showMore)),
      ],
    );
  }

  static String _signed(num value) {
    final text = value is int ? '${value.abs()}' : value.abs().toStringAsFixed(3);
    if (num.parse(text) == 0) return text;
    return '${value > 0 ? '+' : '−'}$text';
  }
}
