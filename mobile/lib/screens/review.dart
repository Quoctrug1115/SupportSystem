/// One message in detail. [MessageReview] shows a new result that can be saved, [CaseReview] a saved case.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/client.dart';
import '../api/endpoints.dart';
import '../api/models.dart';
import '../texts.dart';
import '../theme.dart';
import '../widgets/analysis.dart';
import '../widgets/common.dart';

class MessageReview extends StatefulWidget {
  const MessageReview({required this.title, required this.origin, required this.load, required this.source, this.runCode, this.madeUp = false, this.canClear = false, super.key});
  final String title;
  final String origin;
  final bool madeUp;
  final String? runCode;
  final Future<Analysis> Function() load;
  final Source source; // what is saved with "Save case"
  final bool canClear;

  @override
  State<MessageReview> createState() => _MessageReviewState();
}

class _MessageReviewState extends State<MessageReview> {
  Decision _decision = Decision.pending;
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save(Texts t) async {
    final saved = await context.read<Api>().saveCase(widget.source, _decision, _note.text.trim());
    if (!mounted) return;
    say(context, t.savedAs(saved.code));
    Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => CaseReview(saved.id)));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return _ReviewPage(
      child: Load(
        load: widget.load,
        builder: (context, analysis) => _ReviewList(
          title: widget.title,
          origin: widget.origin,
          madeUp: widget.madeUp,
          children: [
            AnalysisView(analysis, runCode: widget.runCode),
            _DecisionForm(decision: _decision, note: _note, onChanged: (decision) => setState(() => _decision = decision)),
            Text(t.masked, style: Theme.of(context).textTheme.bodySmall),
            WorkButton(label: t.saveCase, onPressed: () => _save(t)),
            // Nothing was stored, so leaving the page and emptying the input field is all there is to clear.
            if (widget.canClear) WorkButton(label: t.clearMessage, primary: false, onPressed: () async => Navigator.pop(context, true)),
          ],
        ),
      ),
    );
  }
}

class CaseReview extends StatelessWidget {
  const CaseReview(this.id, {super.key});
  final int id;

  @override
  Widget build(BuildContext context) {
    return _ReviewPage(
      child: Load(load: () => context.read<Api>().caseById(id), builder: (context, item) => _CaseBody(item)),
    );
  }
}

class _CaseBody extends StatefulWidget {
  const _CaseBody(this.item);
  final Case item;

  @override
  State<_CaseBody> createState() => _CaseBodyState();
}

class _CaseBodyState extends State<_CaseBody> {
  late Case _item = widget.item;
  late Decision _decision = _item.decision;
  late final _note = TextEditingController(text: _item.note)..addListener(() => setState(() {}));

  @override
  void didUpdateWidget(_CaseBody old) {
    super.didUpdateWidget(old);
    if (old.item == widget.item) return;
    _item = widget.item; // loaded again, maybe after a change in the web app
    _decision = _item.decision;
    _note.text = _item.note;
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _change(Future<Case> request) async {
    final item = await request;
    if (mounted) setState(() => _item = item);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final item = _item;
    final api = context.read<Api>();
    final changed = _decision != item.decision || _note.text.trim() != item.note;
    return _ReviewList(
      title: item.code,
      origin: '${shortDate(item.createdAt)}${item.runCode == null ? '' : ', ${item.runCode}'}',
      madeUp: item.madeUp,
      children: [
        AnalysisView(item.analysis!, runCode: item.runCode),
        _DecisionForm(decision: _decision, note: _note, onChanged: (decision) => setState(() => _decision = decision)),
        WorkButton(
          label: t.saveChanges,
          onPressed: !changed
              ? null
              : () async {
                  await _change(api.updateCase(item.id, _decision, _note.text.trim()));
                  if (context.mounted) say(context, t.updated(item.code));
                },
        ),
        WorkButton(
          label: t.clearMessage,
          primary: false,
          ask: () => confirm(context, title: t.clearTitle, text: t.clearText, action: t.clearMessage),
          onPressed: item.text == null ? null : () => _change(api.clearCase(item.id)),
        ),
        WorkButton(
          label: t.deleteCase,
          primary: false,
          danger: true,
          ask: () => confirm(context, title: t.deleteTitle(item.code), text: t.deleteText, action: t.deleteCase),
          onPressed: () async {
            final page = Navigator.of(context);
            final messenger = ScaffoldMessenger.of(context);
            await api.deleteCase(item.id);
            page.pop();
            messenger.showSnackBar(SnackBar(content: Text(t.deleted(item.code))));
          },
        ),
      ],
    );
  }
}

class _ReviewPage extends StatelessWidget {
  const _ReviewPage({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.t.caseReview, style: Theme.of(context).textTheme.titleMedium)),
    body: SafeArea(child: child),
  );
}

class _ReviewList extends StatelessWidget {
  const _ReviewList({required this.title, required this.origin, required this.madeUp, required this.children});
  final String title;
  final String origin;
  final bool madeUp;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme;
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [Semantics(header: true, child: Text(title, style: style.headlineSmall)), if (madeUp) Tag.demo(context.t)],
              ),
              Text(origin, style: style.bodySmall),
            ],
          ),
          ...children,
        ],
      ),
    );
  }
}

/// What the person decides. The system only recommends.
class _DecisionForm extends StatelessWidget {
  const _DecisionForm({required this.decision, required this.note, required this.onChanged});
  final Decision decision;
  final TextEditingController note;
  final ValueChanged<Decision> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final style = Theme.of(context).textTheme;
    return Section(
      title: t.yourDecision,
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final value in Decision.values)
              ChoiceChip(
                label: Text(t.decision(value)),
                selected: value == decision,
                onSelected: (_) => onChanged(value),
                showCheckmark: false,
                backgroundColor: Colors.white,
                selectedColor: AppColors.brandTint,
                side: BorderSide(color: value == decision ? AppColors.brand : AppColors.line),
                labelStyle: TextStyle(fontFamily: 'BeVietnamPro', fontSize: 14, fontWeight: FontWeight.w600, color: value == decision ? AppColors.brand : AppColors.soft),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(t.decisionNote, style: style.titleSmall),
        const SizedBox(height: 6),
        FieldBox(
          child: TextField(
            controller: note,
            minLines: 2,
            maxLines: 5,
            maxLength: 500,
            decoration: InputDecoration(hintText: t.noteHint, counterText: '', semanticCounterText: ''),
          ),
        ),
      ],
    );
  }
}
