// The two rows of controls above a timetable besides the views: the tabs of Grades (the grades at the left and, at the opposite end of the same
// line, All and each class of the chosen grade) and the filters (grade, class, day) of the other views, always showing what is chosen.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/days.dart' show dayNames;
import '../ui/kit.dart';
import 'tt_data.dart';
import 'tt_filter.dart';

/// Grades at the left, All and the classes of the chosen grade at the right; on a phone the classes are a second line. A grade with one class
/// has no class tabs. Both rows scroll when they do not fit.
class TtGradeTabs extends StatelessWidget {
  const TtGradeTabs({super.key, required this.book, required this.grade, required this.stream, required this.onGrade, required this.onStream});
  final TtBook book;
  final String? grade;

  /// The chosen class, null for All.
  final String? stream;
  final ValueChanged<String> onGrade;
  final ValueChanged<String?> onStream;

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final h = wide ? 36.0 : 44.0;
    final grades = book.grades;
    final classes = book.classes(grade: grade);
    final g = grade ?? grades.firstOrNull?.id;
    final gradeTabs = grades.length < 2
        ? null
        : Segments<String>(key: const ValueKey('tt-grades'), items: [for (final x in grades) (x.id, x.name)], value: g ?? '', expand: false, height: h, onChanged: onGrade);
    final streamTabs = classes.length < 2
        ? null
        : Segments<String>(
            key: const ValueKey('tt-streams'),
            items: [('', 'All'), for (final c in classes) (c.id, c.name)],
            value: stream ?? '',
            expand: false,
            height: h,
            onChanged: (v) => onStream(v.isEmpty ? null : v),
          );
    if (gradeTabs == null && streamTabs == null) return const SizedBox.shrink();
    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?gradeTabs,
          if (gradeTabs != null && streamTabs != null) const SizedBox(height: 8),
          ?streamTabs,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: Align(alignment: Alignment.centerLeft, child: gradeTabs ?? const SizedBox.shrink())),
        if (gradeTabs != null && streamTabs != null) const SizedBox(width: 16),
        Expanded(child: Align(alignment: Alignment.centerRight, child: streamTabs ?? const SizedBox.shrink())),
      ],
    );
  }
}

/// The filters: grade and class (as asked), and the day; what is chosen is always on view, and Clear brings everything back. The classes
/// offered are those of the chosen grade.
class TtFilterBar extends StatelessWidget {
  const TtFilterBar({
    super.key,
    required this.book,
    required this.filter,
    required this.onChanged,
    required this.days,
    this.showGrade = true,
    this.showStream = true,
    this.allDays = true,
    this.lead,
    this.shownDay,
  });
  final TtBook book;
  final TtFilter filter;
  final ValueChanged<TtFilter> onChanged;
  final List<int> days;
  final bool showGrade, showStream;

  /// A choice that comes first (the teacher or the subject the filters narrow).
  final Widget? lead;

  /// The day the table shows when one has to be (no "All"), as the page chose it.
  final int? shownDay;

  /// False where one day has to be shown (a table of every class on a phone): no "All" then.
  final bool allDays;

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final grades = book.grades;
    final classes = book.classes(grade: filter.grade);
    final g = showGrade && grades.length > 1;
    final c = showStream && classes.length > 1;
    final dayItems = [if (allDays) (0, 'All days'), for (final d in days) (d, dayNames[d - 1].substring(0, 3))];
    final showDays = days.length > 1;
    final gradeSel = ExSelect<String>(
      key: const ValueKey('tt-filter-grade'),
      label: 'Grade',
      showLabel: false,
      icon: null,
      choices: [for (final x in grades) ExChoice(x.id, x.name)],
      value: filter.grade,
      clearLabel: 'All grades',
      onChanged: (v) => onChanged(filter.chooseGrade(book, v)),
    );
    final streamSel = ExSelect<String>(
      key: const ValueKey('tt-filter-stream'),
      label: 'Class',
      showLabel: false,
      choices: [for (final x in classes) ExChoice(x.id, x.label)],
      value: filter.stream,
      clearLabel: 'All classes',
      onChanged: (v) => onChanged(filter.chooseStream(book, v)),
    );
    final dayTabs = Segments<int>(
      key: const ValueKey('tt-filter-day'),
      items: dayItems,
      value: allDays ? (filter.day ?? 0) : (days.contains(shownDay) ? shownDay! : days.first),
      expand: false,
      height: wide ? 36 : 44,
      onChanged: (v) => onChanged(filter.withDay(v == 0 ? null : v)),
    );
    // only what this bar controls counts: the grade and class tabs of Grades are not filters
    final active = (showGrade && filter.grade != null) || (showStream && filter.stream != null) || filter.day != null;
    final clear = !active
        ? null
        : ExChip(
            key: const ValueKey('tt-filter-clear'),
            label: 'Show everything',
            icon: Icons.close,
            onTap: () => onChanged(TtFilter(grade: showGrade ? null : filter.grade, stream: showStream ? null : filter.stream)),
          );
    if (!g && !c && !showDays && lead == null) return const SizedBox.shrink();
    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (lead != null) ...[lead!, const SizedBox(height: 8)],
          if (g || c)
            Row(
              children: [
                if (g) Expanded(child: gradeSel),
                if (g && c) const SizedBox(width: 8),
                if (c) Expanded(child: streamSel),
              ],
            ),
          if ((g || c) && showDays) const SizedBox(height: 8),
          if (showDays) Align(alignment: Alignment.centerLeft, child: dayTabs),
          if (clear != null) ...[const SizedBox(height: 4), Align(alignment: Alignment.centerLeft, child: clear)],
        ],
      );
    }
    final selects = [
      ?lead,
      if (g) SizedBox(width: 200, child: gradeSel),
      if (c) SizedBox(width: 200, child: streamSel),
    ];
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final selectsW = (lead == null ? 0 : 268) + (g ? 208 : 0) + (c ? 208 : 0);
    final daysW = showDays ? 400 * scale + (clear == null ? 0 : 190 * scale) : 0.0;
    Widget row(List<Widget> kids) => Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        for (final (i, w) in kids.indexed) ...[if (i > 0) const SizedBox(width: 8), w],
      ],
    );
    final daysRow = [if (showDays) Flexible(child: Align(alignment: Alignment.centerLeft, child: dayTabs)), ?clear];
    return LayoutBuilder(
      builder: (context, box) {
        // one line when it all fits, else the choices and under them the days
        if (selects.isEmpty) return row(daysRow);
        if (daysRow.isEmpty) return row(selects);
        if (selectsW + 12 + daysW <= box.maxWidth) return row([...selects, const SizedBox(width: 4), ...daysRow]);
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [row(selects), const SizedBox(height: 8), row(daysRow)]);
      },
    );
  }
}
