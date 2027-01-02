/// Check any message, and the messages of the demo session that need attention.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/client.dart';
import '../api/endpoints.dart';
import '../api/models.dart';
import '../texts.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'review.dart';

enum _Filter {
  attention,
  high,
  review,
  warnings,
  all;

  bool accepts(RunItem item) => switch (this) {
    attention => item.level != Level.low || item.warned,
    high => item.level == Level.high,
    review => item.needsReview,
    warnings => item.warned,
    all => true,
  };

  String name(Texts t) => switch (this) {
    attention => t.needsAttention,
    high => t.spamSignals,
    review => t.needsReview,
    warnings => t.scamWarnings,
    all => t.allMessages,
  };
}

typedef _Demo = ({Run run, List<RunItem> items, List<Sample> samples});

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  _Filter _filter = _Filter.attention;

  Future<_Demo> _load() async {
    final api = context.read<Api>();
    final samples = api.samples();
    final run = await api.demoRun();
    return (run: run, items: await api.runItems(run.id), samples: await samples);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final style = Theme.of(context).textTheme;
    return Load(
      load: _load,
      builder: (context, demo) {
        final found = demo.items.reversed.where(_filter.accepts).toList();
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList.list(
                children: [
                  Semantics(header: true, child: Text(t.checkMessage, style: style.headlineSmall)),
                  const SizedBox(height: 12),
                  _Numbers(demo, filter: _filter, onFilter: (filter) => setState(() => _filter = filter)),
                  const SizedBox(height: 12),
                  _CheckMessage(demo.samples),
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 4, 4),
              sliver: SliverToBoxAdapter(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Semantics(header: true, child: Text(t.reviewList, style: style.titleMedium)),
                    PopupMenuButton<_Filter>(
                      tooltip: t.filter,
                      color: Colors.white,
                      onSelected: (filter) => setState(() => _filter = filter),
                      itemBuilder: (_) => [for (final filter in _Filter.values) CheckedPopupMenuItem(value: filter, checked: filter == _filter, child: Text(filter.name(t)))],
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_filter.name(t), style: style.labelLarge?.copyWith(color: AppColors.brand)),
                            const Icon(Icons.arrow_drop_down, color: AppColors.brand),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (found.isEmpty) SliverToBoxAdapter(child: Center(child: Text(t.noMatch, style: style.bodySmall))),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              sliver: DecoratedSliver(
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.line)),
                sliver: SliverList.separated(
                  itemCount: found.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) => Material(type: MaterialType.transparency, child: RunItemRow(found[i], run: demo.run)),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// A message of a run. Opens its details.
class RunItemRow extends StatelessWidget {
  const RunItemRow(this.item, {required this.run, super.key});
  final RunItem item;
  final Run run;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return MessageRow(
      id: item.messageId,
      text: item.text,
      level: item.level,
      score: item.score,
      status: t.action(item.recommendation),
      tag: item.warned ? const Icon(Icons.gpp_maybe_outlined, size: 16, color: AppColors.high) : null,
      onTap: () => openRunItem(context, run, position: item.position, messageId: item.messageId, label: item.label),
    );
  }
}

void openRunItem(BuildContext context, Run run, {required int position, required String messageId, required Label label}) {
  final t = context.read<LanguageSettings>().texts;
  final api = context.read<Api>();
  Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => MessageReview(
        title: messageId,
        origin: t.fromUci(null, t.label(label)),
        runCode: run.code,
        load: () => api.runItemAnalysis(run.id, position),
        source: {'run_id': run.id, 'position': position},
      ),
    ),
  );
}

class _Numbers extends StatelessWidget {
  const _Numbers(this.demo, {required this.filter, required this.onFilter});
  final _Demo demo;
  final _Filter filter;
  final ValueChanged<_Filter> onFilter;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final style = Theme.of(context).textTheme;
    int count(_Filter filter) => demo.items.where(filter.accepts).length;
    final tiles = [(_Filter.all, t.messages), (_Filter.high, t.spamSignals), (_Filter.review, t.needsReview), (_Filter.warnings, t.scamWarnings)];
    return Section(
      children: [
        Text(t.demoSession(demo.run.code), style: style.bodySmall),
        const SizedBox(height: 8),
        NumberTiles(
          names: [for (final (_, name) in tiles) name],
          padding: 12,
          tile: (i) {
            final (tile, name) = tiles[i];
            return Semantics(
              button: true,
              selected: tile == filter,
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => onFilter(tile),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: tile == filter ? AppColors.brandTint : null, borderRadius: BorderRadius.circular(8)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${count(tile)}', style: const TextStyle(fontSize: 26, height: 1.2, fontWeight: FontWeight.w700)),
                      Text(name, style: style.bodySmall),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _CheckMessage extends StatefulWidget {
  const _CheckMessage(this.samples);
  final List<Sample> samples;

  @override
  State<_CheckMessage> createState() => _CheckMessageState();
}

class _CheckMessageState extends State<_CheckMessage> {
  final _text = TextEditingController();
  Sample? _sample; // null as soon as the text is typed or changed

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _pick(Sample? sample) => setState(() {
    _sample = sample;
    _text.text = sample?.text ?? '';
  });

  Future<void> _analyze(Texts t) async {
    final api = context.read<Api>();
    final sample = _sample;
    final Source source = sample == null ? {'text': _text.text} : {'sample_id': sample.id};
    final cleared = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => MessageReview(
          title: sample?.title ?? t.yourMessage,
          origin: sample == null ? t.notSaved : (sample.madeUp ? t.madeUp : t.fromUci(sample.messageId, t.label(sample.label!))),
          madeUp: sample?.madeUp ?? false,
          load: () => api.analyze(source),
          source: source,
          canClear: true,
        ),
      ),
    );
    if (cleared ?? false) _pick(null);
  }

  Future<void> _more() async {
    final picked = await showModalBottomSheet<Sample>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.95,
        builder: (sheet, scroll) => ListView(
          controller: scroll,
          children: [
            for (final sample in widget.samples)
              ListTile(
                title: Text(sample.title, style: Theme.of(sheet).textTheme.titleSmall),
                subtitle: Text(sample.text, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(sheet).textTheme.bodySmall),
                trailing: sample.madeUp ? Tag.demo(sheet.t) : null,
                onTap: () => Navigator.pop(sheet, sample),
              ),
          ],
        ),
      ),
    );
    if (picked != null) _pick(picked);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Section(
      title: t.pickOrPaste,
      children: [
        LayoutBuilder(
          builder: (context, box) => Wrap(
            spacing: 8,
            children: [
              for (final sample in widget.samples.where((sample) => sample.inDemo))
                ChoiceChip(
                  // A chip forgets its own edges (34) when it counts the lines of a long name, so the width is set here.
                  label: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth - 36),
                    child: Text(sample.title, softWrap: true, maxLines: 4),
                  ),
                  selected: sample == _sample,
                  onSelected: (_) => _pick(sample),
                  showCheckmark: false,
                  backgroundColor: Colors.white,
                  selectedColor: AppColors.brandTint,
                  side: BorderSide(color: sample == _sample ? AppColors.brand : AppColors.line),
                  labelStyle: TextStyle(fontFamily: 'BeVietnamPro', fontSize: 13, fontWeight: FontWeight.w500, color: sample == _sample ? AppColors.brand : AppColors.soft),
                ),
              TextButton(onPressed: _more, child: Text(t.moreSamples)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        FieldBox(
          child: TextField(
            controller: _text,
            minLines: 3,
            maxLines: 8,
            maxLength: 2000,
            scrollPadding: const EdgeInsets.only(bottom: 130), // keeps the button above the keyboard
            // The keyboard must not learn from a message that may be private.
            enableIMEPersonalizedLearning: false,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(hintText: t.messageHint, counterText: '', semanticCounterText: ''),
            onChanged: (_) => setState(() => _sample = null),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: _text.text.trim().isEmpty ? null : () => _analyze(t), child: Text(t.analyze))),
        const SizedBox(height: 8),
        Text(t.notStored, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
