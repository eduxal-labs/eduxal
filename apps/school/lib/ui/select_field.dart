// A proper select for a choice with a known set of answers: it shows the value (or what is there already, even when it is not
// among the choices), opens a list in a sheet, is searchable when long, puts the choices already used in this school first and,
// where a school may need its own word, ends with "Other" to add one. A choice never has an empty string as its value: "none" is
// null. Used by every form that used to take free text for such a thing (book subject, shelf, stock unit, reasons ...).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import 'kit.dart';

/// One choice: the value it stands for (never an empty string), the words shown, and a hint under them.
class SelectChoice<T> {
  const SelectChoice(this.value, this.label, {this.hint, this.used = false});
  final T value;
  final String label;
  final String? hint;

  /// Already used in this school: listed first, under "Used here".
  final bool used;
}

class _Picked<T> {
  const _Picked(this.value);
  final T? value;
}

/// A form field that picks one of [choices]. [other] (when given) adds an "Other" row that asks for a word of the school's own and
/// returns its choice (or null to cancel); [clearLabel] (when given) adds a row that sets the value back to nothing.
class SelectField<T> extends StatelessWidget {
  const SelectField({
    super.key,
    required this.label,
    required this.choices,
    required this.value,
    required this.onChanged,
    this.other,
    this.otherLabel = 'Other',
    this.clearLabel,
    this.hint,
    this.searchAbove = 8,
    this.icon,
    this.enabled = true,
  });
  final String label;
  final List<SelectChoice<T>> choices;
  final T? value;
  final ValueChanged<T?> onChanged;
  final Future<SelectChoice<T>?> Function(BuildContext context)? other;
  final String otherLabel;
  final String? clearLabel;
  final String? hint;

  /// A search box shows when there are more choices than this.
  final int searchAbove;
  final IconData? icon;
  final bool enabled;

  /// The words for the value: its choice's label, else the value itself (free text that was there before stays valid and shown).
  String? get shown {
    if (value == null) return null;
    for (final c in choices) {
      if (c.value == value) return c.label;
    }
    return '$value';
  }

  @override
  Widget build(BuildContext context) {
    final text = shown;
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: !enabled ? null : () => _open(context),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            enabled: enabled,
            suffixIcon: Icon(icon ?? LucideIcons.chevronDown, size: 18, color: Ex.muted),
          ),
          isEmpty: text == null,
          child: text == null ? null : Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.text(size: 15)),
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context) async {
    final picked = await openSheet<_Picked<T>>(
      context,
      title: label,
      scrolls: false,
      builder: (c) => _Choices<T>(choices: choices, value: value, other: other, otherLabel: otherLabel, clearLabel: clearLabel, searchAbove: searchAbove),
    );
    if (picked != null) onChanged(picked.value);
  }
}

class _Choices<T> extends StatefulWidget {
  const _Choices({required this.choices, required this.value, required this.other, required this.otherLabel, required this.clearLabel, required this.searchAbove});
  final List<SelectChoice<T>> choices;
  final T? value;
  final Future<SelectChoice<T>?> Function(BuildContext)? other;
  final String otherLabel;
  final String? clearLabel;
  final int searchAbove;
  @override
  State<_Choices<T>> createState() => _ChoicesState<T>();
}

class _ChoicesState<T> extends State<_Choices<T>> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase();
    final shown = [for (final c in widget.choices) if (q.isEmpty || c.label.toLowerCase().contains(q) || (c.hint ?? '').toLowerCase().contains(q)) c];
    final used = [for (final c in shown) if (c.used) c];
    final rest = [for (final c in shown) if (!c.used) c];
    Widget row(SelectChoice<T> c) => _ChoiceRow(label: c.label, hint: c.hint, on: c.value == widget.value, onTap: () => Navigator.of(context).pop(_Picked<T>(c.value)));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.choices.length > widget.searchAbove)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TextField(
              autofocus: false,
              decoration: const InputDecoration(hintText: 'Search', prefixIcon: Icon(LucideIcons.search, size: 18)),
              onChanged: (v) => setState(() => _q = v),
            ),
          ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [
              if (widget.clearLabel != null) _ChoiceRow(label: widget.clearLabel!, on: widget.value == null, muted: true, onTap: () => Navigator.of(context).pop(_Picked<T>(null))),
              if (used.isNotEmpty && rest.isNotEmpty) const _Label('Used here'),
              for (final c in used) row(c),
              if (used.isNotEmpty && rest.isNotEmpty) const _Label('All'),
              for (final c in rest) row(c),
              if (shown.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 18), child: Text('Nothing matches.', style: Ex.text(size: 14, color: kMuted))),
              if (widget.other != null)
                _ChoiceRow(
                  label: widget.otherLabel,
                  icon: LucideIcons.plus,
                  on: false,
                  onTap: () async {
                    final c = await widget.other!(context);
                    if (c != null && context.mounted) Navigator.of(context).pop(_Picked<T>(c.value));
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 12, 2, 4),
    child: Text(text.toUpperCase(), style: Ex.text(size: 11.5, weight: FontWeight.w700, color: kMuted)),
  );
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({required this.label, required this.on, required this.onTap, this.hint, this.icon, this.muted = false});
  final String label;
  final String? hint;
  final bool on;
  final bool muted;
  final IconData? icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(10),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Row(
          children: [
            if (icon != null) ...[Icon(icon, size: 18, color: Ex.ink), const SizedBox(width: 10)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: Ex.text(size: 15, weight: on ? FontWeight.w600 : FontWeight.w400, color: muted ? kMuted : Ex.ink)),
                  if (hint != null && hint!.isNotEmpty) Text(hint!, style: Ex.text(size: 12.5, color: kMuted)),
                ],
              ),
            ),
            if (on) const Icon(LucideIcons.check, size: 18, color: Ex.tealInk),
          ],
        ),
      ),
    ),
  );
}

/// Asks for a word of the school's own (what "Other" opens). Returns it trimmed, or null when cancelled or empty.
Future<String?> askWord(BuildContext context, {required String title, String label = 'Name', int max = 60}) async {
  final r = await showDialog<String>(context: context, builder: (c) => _WordDialog(title: title, label: label, max: max));
  return r == null || r.isEmpty ? null : r;
}

class _WordDialog extends StatefulWidget {
  const _WordDialog({required this.title, required this.label, required this.max});
  final String title;
  final String label;
  final int max;
  @override
  State<_WordDialog> createState() => _WordDialogState();
}

class _WordDialogState extends State<_WordDialog> {
  final _ctl = TextEditingController();

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(controller: _ctl, autofocus: true, maxLength: widget.max, decoration: InputDecoration(labelText: widget.label), onSubmitted: (v) => Navigator.of(context).pop(v.trim())),
    actions: [
      TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
      FilledButton(onPressed: () => Navigator.of(context).pop(_ctl.text.trim()), child: const Text('Add')),
    ],
  );
}

/// A select over plain words: the words already [used] in this school first, then the fixed [options], and (when [allowOther]) "Other"
/// to add a word of the school's own. The value is the word itself, or null for none.
class WordSelect extends StatelessWidget {
  const WordSelect({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.options = const [],
    this.used = const [],
    this.allowOther = true,
    this.clearLabel,
    this.otherTitle,
    this.max = 60,
    this.hint,
  });
  final String label;
  final String? value;
  final ValueChanged<String?> onChanged;
  final List<String> options;
  final List<String> used;
  final bool allowOther;
  final String? clearLabel;
  final String? otherTitle;
  final int max;
  final String? hint;

  /// The choices: used words first (once each), then the rest of the options; a value that is neither stays listed so it stays valid.
  List<SelectChoice<String>> get choices {
    final seen = <String>{};
    final out = <SelectChoice<String>>[];
    for (final w in [...used, if (value != null && value!.isNotEmpty) value!]) {
      final t = w.trim();
      if (t.isNotEmpty && seen.add(t.toLowerCase())) out.add(SelectChoice(t, t, used: true));
    }
    for (final w in options) {
      if (seen.add(w.toLowerCase())) out.add(SelectChoice(w, w));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) => SelectField<String>(
    label: label,
    hint: hint,
    value: value == null || value!.isEmpty ? null : value,
    choices: choices,
    clearLabel: clearLabel,
    onChanged: onChanged,
    other: allowOther
        ? (c) async {
            final w = await askWord(c, title: otherTitle ?? 'Another ${label.toLowerCase()}', label: label, max: max);
            return w == null ? null : SelectChoice(w, w, used: true);
          }
        : null,
  );
}

/// A form field (for openForm) that is a [WordSelect]: the words already used first, the fixed [options], and "Other" for a word of the
/// school's own. It draws its own label; the value reads like any text field's.
FieldSpec wordField(
  String name,
  String label, {
  List<String> options = const [],
  List<String> used = const [],
  bool required = false,
  String? value,
  bool allowOther = true,
  String? hint,
}) => FieldSpec(
  name,
  label,
  value: value,
  required: required,
  hint: hint,
  custom: (c, v, set) => WordSelect(label: label, value: v, options: options, used: used, allowOther: allowOther, clearLabel: required ? null : 'None', onChanged: set),
);
