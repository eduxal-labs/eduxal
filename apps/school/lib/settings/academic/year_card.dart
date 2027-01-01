// One academic year as a card on the Academics page: its name (the current year marked), its dates and how many terms it has; opened, it lists its terms with their dates and where
// each one is (over, current or ahead). A year and a term each have a small menu for the changes the person may make.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../../ui/kit.dart';
import '../../ui/scope.dart';
import 'year_actions.dart';
import 'years_data.dart';

const _day = 86400000;

/// Jun 2026: a year runs over many months, so its row gives the months.
String _months(int ms) => DateFormat.yMMM().format(DateTime.fromMillisecondsSinceEpoch(ms));

class YearCard extends StatelessWidget {
  const YearCard({super.key, required this.year, required this.now, required this.open, required this.onToggle, required this.onOpenTerm});
  final YearRow year;
  final int now;
  final bool open;
  final VoidCallback onToggle;
  final void Function(YearTerm) onOpenTerm;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final a = s.access;
    final cur = year.current(now);
    final menu = <ExMenuItem<String>>[
      if (year.real && a.anywhere('terms', 'year_edit')) const ExMenuItem('rename', 'Rename', icon: LucideIcons.pencil),
      if (year.real && a.anywhere('terms', 'add') && year.terms.length < 6) const ExMenuItem('add', 'Add a term', icon: LucideIcons.plus),
      if (year.real && a.anywhere('terms', 'year_delete')) const ExMenuItem('delete', 'Delete', icon: LucideIcons.trash2, danger: true, divider: true),
    ];
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: Ex.white, border: Border.all(color: cur ? Ex.teal : kCardBorder), borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            expanded: open,
            child: Item(
              icon: Icons.calendar_month_outlined,
              tint: cur ? Tint.teal : Tint.ink,
              title: year.name,
              tag: cur ? 'Current' : null,
              tagTint: Tint.teal,
              meta: '${_months(year.starts)} to ${_months(year.ends)} · ${year.terms.isEmpty ? 'no terms' : plural(year.terms.length, 'term')}',
              onTap: onToggle,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (menu.isNotEmpty)
                    ExMenu<String>(
                      tooltip: 'Changes to ${year.name}',
                      items: menu,
                      onSelected: (v) => switch (v) {
                        'rename' => renameYear(context, year),
                        'add' => addTerm(context, year),
                        _ => deleteYear(context, year),
                      },
                    ),
                  SizedBox(
                    width: 36,
                    child: AnimatedRotation(turns: open ? 0.5 : 0, duration: const Duration(milliseconds: 180), child: const Icon(LucideIcons.chevronDown, size: 18, color: Ex.muted)),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            alignment: Alignment.topCenter,
            curve: Curves.easeOut,
            child: !open
                ? const SizedBox(width: double.infinity)
                : Container(
                    color: const Color(0xFFFAFBFC),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final t in year.terms) ...[
                          const Divider(height: 1, thickness: 1, color: kLine),
                          _TermRow(t, now, a.anywhere('terms', 'edit'), a.anywhere('terms', 'delete'), () => onOpenTerm(t)),
                        ],
                        if (year.terms.isEmpty) Padding(padding: const EdgeInsets.all(16), child: Text('This year has no terms.', style: Ex.text(size: 14, color: kMuted))),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _TermRow extends StatelessWidget {
  const _TermRow(this.t, this.now, this.mayEdit, this.mayDelete, this.onOpen);
  final YearTerm t;
  final int now;
  final bool mayEdit;
  final bool mayDelete;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final w = t.when(now);
    final menu = <ExMenuItem<String>>[
      if (mayEdit) const ExMenuItem('dates', 'Change the dates', icon: LucideIcons.pencil),
      if (mayDelete) const ExMenuItem('delete', 'Delete', icon: LucideIcons.trash2, danger: true, divider: true),
    ];
    final week = w == When.current ? ' · week ${(now - t.starts) ~/ (7 * _day) + 1}' : '';
    return Item(
      icon: Icons.event_outlined,
      tint: switch (w) { When.current => Tint.teal, When.over => Tint.muted, When.ahead => Tint.ink },
      title: t.word,
      tag: switch (w) { When.current => 'Current', When.over => 'Over', When.ahead => 'Ahead' },
      tagTint: switch (w) { When.current => Tint.teal, When.over => Tint.muted, When.ahead => Tint.amber },
      meta: '${date(t.starts)} to ${date(t.ends)}$week',
      onTap: onOpen,
      trailing: menu.isEmpty
          ? null
          : ExMenu<String>(
              tooltip: 'Changes to ${t.word}',
              items: menu,
              onSelected: (v) => v == 'dates' ? editTermDates(context, t) : deleteOneTerm(context, t),
            ),
    );
  }
}
