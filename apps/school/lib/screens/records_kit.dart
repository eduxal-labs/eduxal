// Small forms for the records screens: ask a few things in a sheet, or pick one of a list.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, pickOne;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../ui/kit.dart';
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

/// One thing to ask. [options] makes it a choice (value, label); [number] a whole number.
class Ask {
  const Ask(this.key, this.label, {this.hint, this.number = false, this.optional = false, this.options, this.initial = '', this.lines = 1});
  final String key;
  final String label;
  final String? hint;
  final bool number;
  final bool optional;
  final List<(String, String)>? options;
  final String initial;
  final int lines;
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
  late final Map<String, TextEditingController> text = {for (final f in widget.fields) f.key: TextEditingController(text: f.initial)};
  late final Map<String, String> picked = {for (final f in widget.fields) if (f.options != null) f.key: f.initial.isNotEmpty ? f.initial : f.options!.first.$1};

  @override
  void dispose() {
    for (final c in text.values) {
      c.dispose();
    }
    super.dispose();
  }

  bool get valid => widget.fields.every((f) {
    if (f.options != null) return true;
    final v = text[f.key]!.text.trim();
    if (v.isEmpty) return f.optional;
    return !f.number || int.tryParse(v) != null;
  });

  Map<String, String> get values => {
    for (final f in widget.fields) f.key: f.options != null ? picked[f.key]! : text[f.key]!.text.trim(),
  };

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      if (widget.note != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Note(widget.note!, tint: Tint.muted)),
      for (final f in widget.fields)
        Field(
          label: f.label,
          hint: f.optional ? 'Optional' : null,
          child: f.options != null
              ? Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [for (final o in f.options!) Toggle(o.$2, on: picked[f.key] == o.$1, onTap: () => setState(() => picked[f.key] = o.$1))],
                )
              : TextField(
                  controller: text[f.key],
                  keyboardType: f.number ? TextInputType.number : TextInputType.text,
                  minLines: f.lines,
                  maxLines: f.lines + (f.lines > 1 ? 2 : 0),
                  onChanged: (_) => setState(() {}),
                  decoration: box(hint: f.hint),
                ),
        ),
      SheetButtons(primary: widget.action, onPrimary: valid ? () => Navigator.of(context).pop(values) : null),
    ],
  );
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
