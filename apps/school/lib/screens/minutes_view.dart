// Reading the minutes of a meeting: the entries one under another with photo, name, time and words, a filter by person, the decisions and the tasks as their
// own short lists (tasks ticked off here), and minutes that were written as one text before, shown in full.

import 'package:eduxal_core/content.dart' as rich;
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../ui/kit.dart';
import '../ui/person_row.dart';
import '../ui/select_field.dart';
import 'dept_kit.dart';
import 'minutes_model.dart';

final _clock = DateFormat('HH:mm');
final _day = DateFormat('d MMM');
String clockOf(int ms) => _clock.format(DateTime.fromMillisecondsSinceEpoch(ms));
String dayOf(int ms) => _day.format(DateTime.fromMillisecondsSinceEpoch(ms));

/// Words with the little formatting minutes written before have (bold, lists, tables): drawn as such; plain words are plain text.
Widget saidText(String said, {double size = 15}) {
  final style = Ex.text(size: size, color: Ex.ink, height: 1.45);
  final marked = said.contains('\n') || said.contains('*') || said.contains(r'$') || said.contains('<');
  return marked ? rich.RichView(said, style: style) : Text(said, style: style);
}

/// One entry: the person's photo and name (or "Whole meeting"), when it was written, what was said, and what kind it is. A task shows who does it and by
/// when, and may be ticked off ([done] null = not a task being followed, as in a draft).
class EntryTile extends StatelessWidget {
  const EntryTile({super.key, required this.entry, required this.names, this.onTap, this.done, this.onTick, this.trailing, this.number});
  final MinuteEntry entry;

  /// Names of people by id.
  final String Function(String id) names;
  final VoidCallback? onTap;

  /// For a task: when it was ticked off.
  final int? done;
  final VoidCallback? onTick;
  final Widget? trailing;
  final int? number;

  @override
  Widget build(BuildContext context) {
    final k = Kind.of(entry.kind);
    final who = entry.person;
    final accent = switch (k) { Kind.decision => Ex.teal, Kind.task => const Color(0xFFE8A33D), _ => Colors.transparent };
    final head = Row(
      children: [
        Flexible(
          child: Text(who == null ? 'Whole meeting' : names(who), maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.text(size: 14.5, weight: FontWeight.w700)),
        ),
        const SizedBox(width: 8),
        Text(clockOf(entry.at), style: Ex.text(size: 12.5, color: kMuted)),
        if (k != Kind.talk) ...[const SizedBox(width: 8), Pill(k.label, tint: k.tint)],
      ],
    );
    final taskLine = entry.kind == 2 && entry.who != null
        ? Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                if (onTick != null || done != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Icon(done == null ? Icons.radio_button_unchecked : Icons.check_circle, size: 18, color: done == null ? kMuted : Ex.tealInk),
                  ),
                Flexible(
                  child: Text(
                    [names(entry.who!), if (entry.due != null) 'by ${dayOf(entry.due!)}', if (done != null) 'done'].join(' · '),
                    style: Ex.text(size: 13.5, weight: FontWeight.w600, color: done == null ? kBody : Ex.tealInk),
                  ),
                ),
              ],
            ),
          )
        : const SizedBox.shrink();
    return Material(
      color: Ex.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: kCardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: accent),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      who == null
                          ? Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(color: Ex.paper3, borderRadius: BorderRadius.circular(18)),
                              child: const Icon(LucideIcons.users, size: 18, color: kBody),
                            )
                          : PersonPhoto(kind: PersonKind.user, id: who, name: names(who), size: 36),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [head, const SizedBox(height: 4), saidText(entry.said), taskLine],
                        ),
                      ),
                      ?trailing,
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The filter of a list of entries: all of them, or one person's (or the whole meeting's).
class PersonFilter extends StatelessWidget {
  const PersonFilter({super.key, required this.people, required this.value, required this.onChanged});

  /// Who spoke: id and name.
  final List<({String id, String name})> people;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => SelectField<String>(
    label: 'Show',
    value: value,
    clearLabel: 'Everyone',
    choices: [
      const SelectChoice('', 'The whole meeting'),
      for (final p in people) SelectChoice(p.id, p.name),
    ],
    onChanged: onChanged,
    searchAbove: 12,
  );
}

/// A heading with a count, over a block of the page.
class Block extends StatelessWidget {
  const Block({super.key, required this.title, required this.children, this.count, this.trailing, this.top = 24});
  final String title;
  final int? count;
  final List<Widget> children;
  final Widget? trailing;
  final double top;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 10),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 2,
            children: [Text(count == null ? title : '$title · $count', style: Ex.heading(size: 16)), ?trailing],
          ),
        ),
        for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(height: 8), children[i]],
      ],
    ),
  );
}
