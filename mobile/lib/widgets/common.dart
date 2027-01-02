/// Small building blocks shared by every screen.
library;

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../texts.dart';
import '../theme.dart';

/// Loads something from the API. Shows progress, a problem with "Try again", or the result.
/// Pulling down loads it again, and so does a new value of [reloadOn].
class Load<T> extends StatefulWidget {
  const Load({required this.load, required this.builder, this.reloadOn, super.key});
  final Future<T> Function() load;
  final Widget Function(BuildContext context, T value) builder;
  final Object? reloadOn;

  @override
  State<Load<T>> createState() => _LoadState<T>();
}

class _LoadState<T> extends State<Load<T>> {
  T? _value;
  Object? _error;
  int _latest = 0;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void didUpdateWidget(Load<T> old) {
    super.didUpdateWidget(old);
    if (old.reloadOn != widget.reloadOn) _reload();
  }

  Future<void> _reload() async {
    final number = ++_latest;
    T? value;
    Object? error;
    try {
      value = await widget.load();
    } on Exception catch (problem) {
      error = problem;
    }
    if (!mounted || number != _latest) return; // a newer request replaced this one
    setState(() {
      _error = error;
      if (error == null) _value = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Align(alignment: Alignment.topCenter, child: Problem(_error, onRetry: () => setState(() {
          _error = null;
          _reload();
        }))),
      );
    }
    final value = _value;
    if (value == null) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(onRefresh: _reload, child: widget.builder(context, value));
  }
}

class Problem extends StatelessWidget {
  const Problem(this.error, {this.onRetry, super.key});
  final Object? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (error == null) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.highTint, borderRadius: BorderRadius.circular(10)),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: AppColors.high),
            const SizedBox(width: 10),
            Expanded(child: Text(context.t.problem(error), style: const TextStyle(color: AppColors.high))),
            if (onRetry != null) TextButton(onPressed: onRetry, child: Text(context.t.retry)),
          ],
        ),
      ),
    );
  }
}

/// A white box with an optional title.
class Section extends StatelessWidget {
  const Section({required this.children, this.title, this.aside, super.key});
  final String? title;
  final Widget? aside;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.line)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Expanded(child: Semantics(header: true, child: Text(title!, style: Theme.of(context).textTheme.titleMedium))),
                  ?aside,
                ],
              ),
            ),
          ...children,
        ],
      ),
    );
  }
}

/// Numbers with their names, next to each other. With large text or on a narrow screen, where the longest word of a
/// name would be cut in two, there are only two in a row.
class NumberTiles extends StatelessWidget {
  const NumberTiles({required this.names, required this.tile, this.spacing = 0, this.padding = 0, super.key});
  final List<String> names;
  final Widget Function(int index) tile;
  final double spacing;
  final double padding; // the empty space inside a tile, left and right together

  @override
  Widget build(BuildContext context) {
    var word = 0.0;
    for (final name in names) {
      final text = TextPainter(
        text: TextSpan(text: name, style: Theme.of(context).textTheme.bodySmall),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      word = max(word, text.minIntrinsicWidth);
      text.dispose();
    }
    return LayoutBuilder(
      builder: (context, box) {
        final all = names.length;
        final inRow = (box.maxWidth - spacing * (all - 1)) / all - padding > word ? all : 2;
        return Column(
          spacing: 8,
          children: [
            for (var first = 0; first < all; first += inRow)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: spacing,
                children: [for (var i = first; i < first + inRow; i++) Expanded(child: tile(i))],
              ),
          ],
        );
      },
    );
  }
}

/// A short word on a colored background, such as "High" or "Warning".
class Tag extends StatelessWidget {
  const Tag(this.text, {required this.color, required this.tint, this.icon, super.key});

  Tag.level(Level level, Texts t, {int? score, super.key}) : text = score == null ? t.level(level) : '${t.level(level)} $score', color = level.color, tint = level.tint, icon = level.icon;
  Tag.warning(Texts t, {super.key}) : text = t.warning, color = AppColors.high, tint = AppColors.highTint, icon = Icons.gpp_maybe_outlined;
  Tag.demo(Texts t, {super.key}) : text = t.demo, color = AppColors.unsure, tint = AppColors.unsureTint, icon = null;

  final String text;
  final Color color;
  final Color tint;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 15, color: color), const SizedBox(width: 5)],
          Flexible(child: Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color))),
        ],
      ),
    );
  }
}

/// One message in a list: its ID, what was found in words, the text, and the score.
class MessageRow extends StatelessWidget {
  const MessageRow({required this.id, required this.text, required this.level, required this.score, required this.status, required this.onTap, this.tag, super.key});
  final String id;
  final String? text;
  final Level level;
  final int? score;
  final String status;
  final Widget? tag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: level.color, shape: BoxShape.circle)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [Text(id, style: style.titleSmall), ?tag]),
                  Text('${context.t.level(level)} / $status', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: level.color)),
                  Text(
                    text ?? context.t.clearedShort,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text == null ? style.bodySmall?.copyWith(fontStyle: FontStyle.italic) : style.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(score == null ? '—' : '$score', style: style.titleMedium),
            const Icon(Icons.chevron_right, color: AppColors.soft),
          ],
        ),
      ),
    );
  }
}

/// Rows in one white box with lines between them.
class RowBox extends StatelessWidget {
  const RowBox({required this.children, super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppColors.line)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, child) in children.indexed) ...[if (i > 0) const Divider(height: 1), child],
        ],
      ),
    );
  }
}

/// One choice from a list. Each option has its value and its name.
class Picker<T> extends StatelessWidget {
  const Picker({required this.label, required this.value, required this.options, required this.onChanged, this.fillColor, super.key});
  final String label;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T?>? onChanged;
  final Color? fillColor;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
    initialValue: value,
    isExpanded: true,
    style: Theme.of(context).textTheme.bodyLarge,
    decoration: InputDecoration(labelText: label, fillColor: fillColor),
    itemHeight: null, // a long name takes two lines in the open list
    items: [for (final MapEntry(:key, value: name) in options.entries) DropdownMenuItem(value: key, child: Text(name))],
    // The closed field has one line. A name that is too long for it gets smaller, so it is never cut.
    selectedItemBuilder: (_) => [for (final name in options.values) FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(name))],
    onChanged: onChanged,
  );
}

/// Keeps a text field apart for screen readers. Without it, they read the whole box around it as the field.
class FieldBox extends StatelessWidget {
  const FieldBox({required this.child, super.key});
  final TextField child;

  @override
  Widget build(BuildContext context) => Semantics(container: true, child: child);
}

/// A button that shows progress and cannot be pressed twice while its work is running.
class WorkButton extends StatefulWidget {
  const WorkButton({required this.label, required this.onPressed, this.ask, this.icon, this.primary = true, this.danger = false, super.key});
  final String label;
  final Future<bool> Function()? ask; // the work only starts when the answer is yes, see [confirm]
  final IconData? icon;
  final bool primary;
  final bool danger;
  final Future<void> Function()? onPressed;

  @override
  State<WorkButton> createState() => _WorkButtonState();
}

class _WorkButtonState extends State<WorkButton> {
  bool _busy = false;

  Future<void> _run() async {
    if (widget.ask != null && !await widget.ask!() || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.onPressed!();
    } on Exception catch (error) {
      if (mounted) say(context, context.read<LanguageSettings>().texts.problem(error));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final onPressed = _busy || widget.onPressed == null ? null : _run;
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_busy) const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.5)) else if (widget.icon != null) Icon(widget.icon, size: 20),
        if (_busy || widget.icon != null) const SizedBox(width: 8),
        Flexible(child: Text(widget.label)),
      ],
    );
    if (widget.primary) return FilledButton(onPressed: onPressed, child: content);
    return OutlinedButton(onPressed: onPressed, style: widget.danger ? OutlinedButton.styleFrom(foregroundColor: AppColors.high) : null, child: content);
  }
}

/// A short message at the bottom of the screen.
void say(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

/// Asks before something is deleted. True only when the user confirmed.
Future<bool> confirm(BuildContext context, {required String title, required String text, required String action}) async {
  final cancel = context.read<LanguageSettings>().texts.cancel;
  final answer = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      backgroundColor: Colors.white,
      title: Text(title, style: Theme.of(dialog).textTheme.titleLarge),
      content: Text(text),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(cancel)),
        TextButton(onPressed: () => Navigator.pop(dialog, true), style: TextButton.styleFrom(foregroundColor: AppColors.high), child: Text(action)),
      ],
    ),
  );
  return answer ?? false;
}

String shortDate(DateTime date) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  String two(int n) => '$n'.padLeft(2, '0');
  return '${two(date.day)} ${months[date.month - 1]}, ${two(date.hour)}:${two(date.minute)}';
}
