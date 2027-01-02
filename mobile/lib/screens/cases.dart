/// Saved cases of this user, the same list as in the web app.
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

class CasesScreen extends StatefulWidget {
  const CasesScreen({super.key});

  @override
  State<CasesScreen> createState() => _CasesScreenState();
}

class _CasesScreenState extends State<CasesScreen> {
  Level? _level;
  Decision? _decision;
  bool _warned = false;
  int _pages = 1;

  Future<({CaseSummary summary, List<Case> items, int total})> _load() async {
    final api = context.read<Api>();
    final summary = api.caseSummary();
    final pages = await Future.wait([for (var page = 1; page <= _pages; page++) api.cases(level: _level, decision: _decision, warned: _warned ? true : null, page: page)]);
    return (summary: await summary, items: [for (final page in pages) ...page.items], total: pages.first.total);
  }

  void _filter(VoidCallback change) => setState(() {
    change();
    _pages = 1;
  });

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final style = Theme.of(context).textTheme;
    return Load(
      reloadOn: (context.select((Api api) => api.casesVersion), _level, _decision, _warned, _pages),
      load: _load,
      builder: (context, cases) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Semantics(header: true, child: Text(t.cases, style: style.headlineSmall)),
          const SizedBox(height: 4),
          if (cases.summary.total == 0)
            Padding(padding: const EdgeInsets.only(top: 12), child: Text(t.noCases, style: const TextStyle(color: AppColors.soft)))
          else ...[
            Text(t.caseSummary(cases.summary.total, cases.summary.pending, cases.summary.warnings), style: style.bodySmall),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                _Choice(value: _level, any: t.anyScore, options: Level.values, name: t.level, onChanged: (level) => _filter(() => _level = level)),
                _Choice(value: _decision, any: t.anyDecision, options: Decision.values, name: t.decision, onChanged: (decision) => _filter(() => _decision = decision)),
                FilterChip(
                  label: Text(t.onlyWarnings),
                  selected: _warned,
                  onSelected: (on) => _filter(() => _warned = on),
                  backgroundColor: Colors.white,
                  selectedColor: AppColors.brandTint,
                  side: BorderSide(color: _warned ? AppColors.brand : AppColors.line),
                  labelStyle: _chipText(_warned),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (cases.items.isEmpty) Text(t.noMatch, style: const TextStyle(color: AppColors.soft)) else RowBox(children: [for (final item in cases.items) _CaseRow(item)]),
            if (cases.items.length < cases.total) TextButton(onPressed: () => setState(() => _pages++), child: Text(t.showMore)),
          ],
        ],
      ),
    );
  }
}

TextStyle _chipText(bool active) => TextStyle(fontFamily: 'BeVietnamPro', fontSize: 14, fontWeight: FontWeight.w500, color: active ? AppColors.brand : AppColors.ink);

/// A filter with a menu, where the first entry means "any".
class _Choice<T extends Enum> extends StatelessWidget {
  const _Choice({required this.value, required this.any, required this.options, required this.name, required this.onChanged, super.key});
  final T? value;
  final String any;
  final List<T> options;
  final String Function(T) name;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    final active = value != null;
    return MenuAnchor(
      style: const MenuStyle(backgroundColor: WidgetStatePropertyAll(Colors.white)),
      menuChildren: [
        MenuItemButton(onPressed: () => onChanged(null), child: Text(any)),
        for (final option in options) MenuItemButton(onPressed: () => onChanged(option), child: Text(name(option))),
      ],
      builder: (context, menu, _) => ActionChip(
        label: Row(mainAxisSize: MainAxisSize.min, children: [Text(active ? name(value as T) : any), const Icon(Icons.arrow_drop_down, size: 20)]),
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        backgroundColor: active ? AppColors.brandTint : Colors.white,
        side: BorderSide(color: active ? AppColors.brand : AppColors.line),
        labelStyle: _chipText(active),
      ),
    );
  }
}

class _CaseRow extends StatelessWidget {
  const _CaseRow(this.item);
  final Case item;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return MessageRow(
      id: item.code,
      text: item.text,
      level: item.level,
      score: item.score,
      status: item.decision == Decision.pending ? t.action(item.recommendation) : t.decision(item.decision),
      tag: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [if (item.madeUp) Tag.demo(t), if (item.warned) const Icon(Icons.gpp_maybe_outlined, size: 16, color: AppColors.high)],
      ),
      onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => CaseReview(item.id))),
    );
  }
}
