// A proper select for a choice with a known set of answers: it shows the value (or what is there already, even when it is not
// among the choices), opens a list under it (a sheet on phones), is searchable when long, puts the choices already used in this school first and,
// where a school may need its own word, ends with "Other" to add one. A choice never has an empty string as its value: "none" is
// null. Used by every form that used to take free text for such a thing (book subject, shelf, stock unit, reasons ...).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import 'kit.dart';

/// One choice: the value it stands for (never an empty string), the words shown, and a hint under them.
typedef SelectChoice<T> = ExChoice<T>;

/// A form field that picks one of [choices]: the app's own select (see eduxal_core's ExSelect): a popover under the field on wide screens,
/// a sheet on phones, a search inside when there are more than eight choices, the chosen one marked.
typedef SelectField<T> = ExSelect<T>;

/// Asks for a word of the school's own (what "Other" opens). Returns it trimmed, or null when cancelled or empty.
Future<String?> askWord(BuildContext context, {required String title, String label = 'Name', int max = 60}) async {
  final r = await showExDialog<String>(context: context, builder: (c) => _WordDialog(title: title, label: label, max: max));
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
  Widget build(BuildContext context) => ExDialog(
    title: Text(widget.title),
    content: ExTextField(controller: _ctl, autofocus: true, maxLength: widget.max, decoration: InputDecoration(labelText: widget.label), onSubmitted: (v) => Navigator.of(context).pop(v.trim())),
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
