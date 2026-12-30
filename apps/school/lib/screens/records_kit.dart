// Small forms for the records screens: ask a few things in a sheet, or pick one of a list.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, pickOne;
import 'package:material_ui/material_ui.dart' hide Icons;

import 'package:flutter/services.dart' show FilteringTextInputFormatter;

import '../ui/kit.dart';
import '../ui/select_field.dart';
import 'office_b_common.dart';

/// Icons of the records screens.
abstract final class RIcons {
  static const IconData stock = LucideIcons.package;
  static const IconData tool = LucideIcons.wrench;
  static const IconData pin = LucideIcons.mapPin;
  static const IconData chart = LucideIcons.chartColumn;
  static const IconData minus = LucideIcons.minus;
  static const IconData book = LucideIcons.bookOpen;
  static const IconData bed = LucideIcons.bedDouble;
  static const IconData meal = LucideIcons.utensils;
  static const IconData lab = LucideIcons.flaskConical;
  static const IconData house = LucideIcons.house;
  static const IconData out = LucideIcons.logOut;
  static const IconData list = LucideIcons.clipboardList;
  static const IconData settings = LucideIcons.settings;
  static const IconData low = LucideIcons.trendingDown;
  static const IconData booked = LucideIcons.calendarCheck;
  static const IconData lend = LucideIcons.bookUp;
  static const IconData expiry = LucideIcons.hourglass;
}

/// One thing to ask. [options] makes it a choice (value, label; values are never an empty string); [words] makes it a select over plain words
/// (the ones in [used] first, and [other] to add a word of the school's own); [date] a date picker; [number] a whole number (within
/// [min] and [max] when given; [signed] allows a minus).
class Ask {
  const Ask(
    this.key,
    this.label, {
    this.hint,
    this.number = false,
    this.optional = false,
    this.options,
    this.initial = '',
    this.lines = 1,
    this.words,
    this.used = const [],
    this.other = true,
    this.date = false,
    this.past = false,
    this.min,
    this.max,
    this.signed = false,
  });
  final String key;
  final String label;
  final String? hint;
  final bool number;
  final bool optional;
  final List<(String, String)>? options;
  final String initial;
  final int lines;
  final List<String>? words;
  final List<String> used;
  final bool other;

  /// A date, asked with a date picker, answered as YYYY-MM-DD. [past]: a day that has gone (else one that has not).
  final bool date;
  final bool past;
  final int? min;
  final int? max;
  final bool signed;
}

/// Asks the questions in a sheet; null when closed without saving. Whole numbers come back as text.
Future<Map<String, String>?> askSheet(BuildContext context, {required String title, required List<Ask> fields, String action = 'Save', String? note}) =>
    sheet<Map<String, String>>(context, title: title, builder: (c) => AskBody(fields: fields, action: action, note: note));

class AskBody extends StatefulWidget {
  const AskBody({super.key, required this.fields, this.action = 'Save', this.note});
  final List<Ask> fields;
  final String action;
  final String? note;
  @override
  State<AskBody> createState() => _AskBodyState();
}

class _AskBodyState extends State<AskBody> {
  late final Map<String, TextEditingController> text = {for (final f in widget.fields) if (f.options == null && f.words == null && !f.date) f.key: TextEditingController(text: f.initial)};
  late final Map<String, String> picked = {for (final f in widget.fields) if (f.options != null) f.key: f.initial.isNotEmpty ? f.initial : f.options!.first.$1};

  /// What a select over words or a date holds (null: nothing chosen).
  late final Map<String, String?> word = {for (final f in widget.fields) if (f.words != null || f.date) f.key: f.initial.isEmpty ? null : f.initial};

  @override
  void initState() {
    super.initState();
    // a choice never has an empty string as its value ("none" is a word of its own)
    assert(widget.fields.every((f) => f.options == null || !f.options!.any((o) => o.$1.isEmpty)), 'an option value is an empty string');
  }

  @override
  void dispose() {
    for (final c in text.values) {
      c.dispose();
    }
    super.dispose();
  }

  String? problem(Ask f) {
    if (f.options != null) return null;
    if (f.words != null || f.date) return word[f.key] == null && !f.optional ? '' : null;
    final v = text[f.key]!.text.trim();
    if (v.isEmpty) return f.optional ? null : '';
    if (!f.number) return null;
    final n = int.tryParse(v);
    if (n == null) return 'A whole number.';
    if (f.min != null && n < f.min!) return 'At least ${f.min}.';
    if (f.max != null && n > f.max!) return 'At most ${f.max}.';
    return null;
  }

  bool get valid => widget.fields.every((f) => problem(f) == null);

  Map<String, String> get values => {
    for (final f in widget.fields) f.key: f.options != null ? picked[f.key]! : (f.words != null || f.date ? (word[f.key] ?? '') : text[f.key]!.text.trim()),
  };

  Widget _field(Ask f) {
    if (f.words != null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: WordSelect(label: f.label, hint: f.hint, value: word[f.key], options: f.words!, used: f.used, allowOther: f.other, clearLabel: f.optional ? 'None' : null, onChanged: (v) => setState(() => word[f.key] = v)),
      );
    }
    if (f.date) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: DateSelect(label: f.label, value: word[f.key], past: f.past, optional: f.optional, onChanged: (v) => setState(() => word[f.key] = v)),
      );
    }
    if (f.options != null && f.options!.length > 5) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: SelectField<String>(label: f.label, value: picked[f.key], choices: [for (final o in f.options!) SelectChoice(o.$1, o.$2)], onChanged: (v) => setState(() => picked[f.key] = v ?? f.options!.first.$1)),
      );
    }
    final bad = problem(f);
    return Field(
      label: f.label,
      hint: f.optional ? 'Optional' : (f.number && f.min != null && f.max != null ? 'From ${f.min} to ${f.max}' : null),
      child: f.options != null
          ? Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final o in f.options!) Toggle(o.$2, on: picked[f.key] == o.$1, onTap: () => setState(() => picked[f.key] = o.$1))],
            )
          : TextField(
              controller: text[f.key],
              keyboardType: f.number ? TextInputType.numberWithOptions(signed: f.signed) : TextInputType.text,
              inputFormatters: f.number ? [FilteringTextInputFormatter.allow(RegExp(f.signed ? r'[-0-9]' : r'[0-9]'))] : null,
              minLines: f.lines,
              maxLines: f.lines + (f.lines > 1 ? 2 : 0),
              onChanged: (_) => setState(() {}),
              decoration: box(hint: f.hint).copyWith(errorText: bad == null || bad.isEmpty ? null : bad),
            ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      if (widget.note != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Note(widget.note!, tint: Tint.muted)),
      for (final f in widget.fields) _field(f),
      SheetButtons(primary: widget.action, onPrimary: valid ? () => Navigator.of(context).pop(values) : null),
    ],
  );
}

/// A date chosen with a date picker: shows the day, answers YYYY-MM-DD (null: none).
class DateSelect extends StatelessWidget {
  const DateSelect({super.key, required this.label, required this.value, required this.onChanged, this.past = false, this.optional = false});
  final String label;
  final String? value;
  final ValueChanged<String?> onChanged;

  /// A day that has gone (else one that has not).
  final bool past;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    final d = value == null ? null : DateTime.tryParse(value!);
    final now = DateTime.now();
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          final r = await showDatePicker(
            context: context,
            initialDate: d ?? now,
            firstDate: past ? DateTime(now.year - 30) : DateTime(now.year, now.month, now.day),
            lastDate: past ? DateTime(now.year, now.month, now.day) : DateTime(now.year + 30),
          );
          if (r != null) onChanged('${r.year.toString().padLeft(4, '0')}-${r.month.toString().padLeft(2, '0')}-${r.day.toString().padLeft(2, '0')}');
        },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            hintText: optional ? 'Optional' : null,
            suffixIcon: d != null && optional
                ? IconButton(tooltip: 'Clear', icon: const Icon(LucideIcons.x, size: 18), onPressed: () => onChanged(null))
                : const Icon(LucideIcons.calendar, size: 18, color: Ex.muted),
          ),
          isEmpty: d == null,
          child: d == null ? null : Text('${d.day} ${const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][d.month - 1]} ${d.year}', style: Ex.text(size: 15)),
        ),
      ),
    );
  }
}

/// Picks one of a list (id, title, meta); null when closed.
Future<String?> pickFrom(BuildContext context, {required String title, required List<(String, String, String?)> items, String empty = 'Nothing to choose from yet.'}) =>
    sheet<String>(
      context,
      title: title,
      builder: (c) => items.isEmpty
          ? Padding(padding: const EdgeInsets.all(8), child: Text(empty, style: Ex.text(size: 14, color: kMuted)))
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [for (final i in items) Choice(title: i.$2, meta: i.$3, selected: false, onTap: () => Navigator.of(c).pop(i.$1))],
            ),
    );

/// A row of one-word buttons in a sheet: the choice made, or null.
Future<String?> pickAction(BuildContext context, {required String title, required List<(String, String)> actions, String? note}) => sheet<String>(
  context,
  title: title,
  builder: (c) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (note != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(note, style: Ex.text(size: 14, color: kMuted))),
      for (final a in actions)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: () => Navigator.of(c).pop(a.$1), child: Text(a.$2)),
        ),
    ],
  ),
);
