// Shared pieces for Office > Exams, Fees, Notices, Health, Discipline and the School tab:
// an area page (main action at the thumb on phones, top right on desktop), tables that become
// stacked rows on phones, a student picker, option lists for sheets, form fields and lookups.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../sync/school.dart';
import '../ui/kit.dart';
import '../ui/selection.dart';
import '../ui/managed_list.dart';
import '../ui/scope.dart';
import '../ui/search.dart' show openSearch;
import '../ui/tabs_row.dart' show AddAction;

/// An Office area's own page: heading, the main action (phone: fixed at the bottom; desktop:
/// top right), lists, and on desktop a right rail.
class AreaPage extends StatelessWidget {
  const AreaPage({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
    this.rail = const [],
    this.action,
    this.onAction,
    this.icon = Icons.add,
    this.asFab = true,
    this.tools = const [],
    this.tabs,
    this.make,
  });

  /// The maker the page belongs to. In a Test school its owner's + (or Add button) offers Manual or Generate; a page with no
  /// + of its own (attendance) gets the Generate button among its tools.
  final Make? make;

  /// The page's tabs (Segments). Phones put them on one line with [tools], so no line holds only
  /// an icon button: the tabs take the room that is left and shrink, then scroll, to fit.
  final Widget? tabs;

  /// Small icon buttons at the right edge of the heading line (e.g. payment details).
  final List<Widget> tools;

  /// Phone: a create action is the round + button at the bottom right; other main actions (e.g.
  /// publish) keep the full-width button at the bottom.
  final bool asFab;
  final IconData icon;
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final List<Widget> rail;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final route = ModalRoute.of(context);
    // Opened on its own (a pushed route) the page has nothing behind it: no Scaffold, so no background, no
    // back button and no name once the route's transition ends. Pages shown inside the shell, or inside a
    // DrillPage / DestPage, already sit on a Scaffold and are left as they are.
    final loose = route is PageRoute && Scaffold.maybeOf(context) == null;
    final back = wide && route is PageRoute && !route.isFirst;
    final body = _body(context, wide: wide, back: back, named: loose || back);
    return loose ? _PushedFrame(title: title, wide: wide, child: body) : body;
  }

  /// The tools, and the Generate button when the page has no + of its own.
  List<Widget> get allTools => [...tools, if (make != null && action == null) MakeTool(make: make!)];

  /// A create action is a round icon button with a tooltip; any other main action (publish, take) keeps its word.
  Widget _addButton() {
    if (icon == Icons.add) return AddAction(action!, onAction, make: make).tip();
    return make == null
        ? FilledButton.icon(onPressed: onAction, icon: Icon(icon, size: 18), label: Text(action!))
        : MakeAnchor(make: make, onManual: onAction, manualTip: action, builder: (c, press) => FilledButton.icon(onPressed: press, icon: Icon(icon, size: 18), label: Text(action!)));
  }

  Widget _body(BuildContext context, {required bool wide, required bool back, required bool named}) => ChromeHost(builder: (context, chrome) => _page(context, chrome, wide: wide, back: back, named: named));

  Widget _page(BuildContext context, PageChrome chrome, {required bool wide, required bool back, required bool named}) {
    // what a list or a tabs row inside gives (its add button and tools) shows in this page's row, and on a phone as its floating +
    return ListenableBuilder(listenable: chrome, builder: (context, _) => _section(context, chrome, wide: wide, back: back, named: named));
  }

  Widget _section(BuildContext context, PageChrome chrome, {required bool wide, required bool back, required bool named}) {
    return SectionPage(
      rail: wide ? rail : const [],
      fabSlot: true,
      fab: action != null && asFab ? AddFab(tooltip: action!, onPressed: onAction, make: make) : (!wide && chrome.add != null ? chrome.add!.fab() : null),
      bottom: action == null || asFab
          ? null
          : FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: onAction,
              child: Text(action!),
            ),
      children: [
        if (back) const Align(alignment: Alignment.centerLeft, child: Padding(padding: EdgeInsets.only(bottom: 10), child: BackSquare())),
        if (tabs != null && !wide)
          ChromeRow(
            chrome: chrome,
            row: (c, ch) => Row(
              children: [
                Expanded(child: tabs!),
                for (final t in allTools) Padding(padding: const EdgeInsets.only(left: 8), child: t),
                for (final t in ch.tools) Padding(padding: const EdgeInsets.only(left: 8), child: t),
                if (ch.filter != null) Padding(padding: const EdgeInsets.only(left: 8), child: ch.filter),
              ],
            ),
          )
        else ...[
          // A page inside a menu (the sidebar and the tabs say where one is) has no title of its own: its tabs, its tools and its
          // add button (an icon button at the far right) share one row. A page opened by drilling in keeps its name and Back.
          if (!named && wide)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ChromeRow(
                    chrome: chrome,
                    row: (c, ch) => tabs != null || allTools.isNotEmpty || ch.filter != null || ch.tools.isNotEmpty || (wide && (action != null || ch.add != null))
                        ? Row(
                            children: [
                              Expanded(
                                child: Align(alignment: Alignment.centerLeft, child: tabs == null ? const SizedBox.shrink() : ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: tabs!)),
                              ),
                              for (final t in allTools) Padding(padding: const EdgeInsets.only(left: 8), child: t),
                              for (final t in ch.tools) Padding(padding: const EdgeInsets.only(left: 8), child: t),
                              if (ch.filter != null) Padding(padding: const EdgeInsets.only(left: 8), child: ch.filter),
                              if (wide && action != null) ...[const SizedBox(width: 8), _addButton()] else if (wide && ch.add != null) ...[const SizedBox(width: 8), ch.add!.tip()],
                            ],
                          )
                        : const SizedBox.shrink(),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(subtitle!, style: Ex.text(size: 14.5, color: kMuted))),
                ],
              ),
            )
          else ...[
            Heading(
              title,
              subtitle: subtitle,
              trailing: allTools.isEmpty && !(wide && action != null)
                  ? null
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final t in allTools) Padding(padding: const EdgeInsets.only(left: 8), child: t),
                        if (wide && action != null) ...[const SizedBox(width: 8), _addButton()],
                      ],
                    ),
            ),
            if (tabs != null) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: tabs!),
              ),
            ],
            // A page with a name of its own, or a phone page with no tabs: the filter button and the bar for what is chosen have a row here.
            ChromeRow(
              chrome: chrome,
              row: (c, ch) => ch.filter == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Align(alignment: Alignment.centerRight, child: ch.filter),
                    ),
            ),
          ],
        ],
        const SizedBox(height: 6),
        ...children,
        if (!wide) ...rail,
      ],
    );
  }
}

/// What an Office page needs when it is opened as a route of its own: the themed background, the back button,
/// the page's name and Search, as a destination opened from More has them (see DestPage).
class _PushedFrame extends StatelessWidget {
  const _PushedFrame({required this.title, required this.wide, required this.child});
  final String title;
  final bool wide;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (wide) return Scaffold(body: child);
    final ctx = School.maybeOf(context);
    return BarToolsScope(
      builder: (context, slot) => Scaffold(
        appBar: AppBar(
          titleSpacing: 4,
          leadingWidth: 62,
          leading: const Center(child: BackSquare(size: 40)),
          title: Text(title, style: Ex.heading(size: 17)),
          actions: [
            slot,
            if (ctx != null) IconButton(tooltip: 'Search', onPressed: () => openSearch(context, ctx), icon: const Icon(Icons.search)),
            const SizedBox(width: 6),
          ],
        ),
        body: child,
      ),
    );
  }
}

/// One column of a table: heading and its share of the width.
class Col {
  const Col(this.label, [this.flex = 1]);
  final String label;
  final int flex;
}

/// One row: cells for desktop; title and meta for the stacked phone row.
class Row4 {
  const Row4(
    this.cells, {
    required this.title,
    this.meta,
    this.right,
    this.rightTint = Tint.muted,
    this.icon = Icons.chevron_right,
    this.tint = Tint.ink,
    this.onTap,
    this.action,
    this.onAction,
    this.leading,
    this.id,
  });
  final List<String> cells;

  /// A person's photo, before the name (the row in a table, the leading of the stacked row).
  final Widget? leading;

  /// What a selection calls this row (null: the row cannot be selected).
  final Object? id;
  final String title;
  final String? meta;
  final String? right;
  final Tint rightTint;
  final IconData icon;
  final Tint tint;
  final VoidCallback? onTap;
  final String? action;
  final VoidCallback? onAction;
}

/// A table with column headings on desktop; stacked rows (name first, details under it) on phones.
class TableGroup extends StatelessWidget {
  const TableGroup({super.key, required this.title, required this.cols, required this.rows, this.empty, this.top = 22, this.trailing});
  final String title;
  final List<Col> cols;
  final List<Row4> rows;
  final String? empty;
  final double top;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    if (!isWide(context)) {
      return Group(
        title: title,
        top: top,
        empty: empty,
        trailing: trailing,
        children: [
          for (final r in rows)
            if (Item(icon: r.icon, leading: r.leading, tint: r.tint, title: r.title, meta: r.meta, right: r.right, rightTint: r.rightTint, onTap: r.onTap, action: r.action, onAction: r.onAction) case final it)
              r.id == null ? it : SelectableItem(id: r.id!, item: it),
        ],
      );
    }
    if (rows.isEmpty && empty == null) return const SizedBox.shrink();
    final head = Container(
      color: const Color(0xFFF7F6F1),
      padding: EdgeInsets.fromLTRB(16 + (SelectableBox.room(context, photos: rows.any((r) => r.leading != null)) ? SelectableBox.slot : 0), 10, 16, 10),
      child: Row(
        children: [
          for (final c in cols)
            Expanded(
              flex: c.flex,
              child: Text(
                c.label,
                style: Ex.text(size: 12.5, weight: FontWeight.w700, color: kMuted),
              ),
            ),
          if (rows.any((r) => r.action != null)) const SizedBox(width: 110),
        ],
      ),
    );
    Widget row(Row4 r) => SelectableBox(
      id: r.id,
      onTap: r.onTap,
      leading: r.leading,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
            children: [
              for (var i = 0; i < cols.length; i++)
                Expanded(
                  flex: cols[i].flex,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Text(
                      i < r.cells.length ? r.cells[i] : '',
                      style: i == 0
                          ? Ex.text(size: 14, weight: FontWeight.w600)
                          : i == cols.length - 1 && r.right != null
                          ? Ex.text(size: 13.5, weight: FontWeight.w600, color: r.rightTint.fg)
                          : Ex.text(size: 13.5, color: kBody),
                    ),
                  ),
                ),
              if (rows.any((x) => x.action != null))
                SizedBox(
                  width: 110,
                  child: r.action == null
                      ? null
                      : Align(
                          alignment: Alignment.centerRight,
                          child: SizedBox(
                            height: 34,
                            child: OutlinedButton(onPressed: r.onAction ?? r.onTap, child: Text(r.action!)),
                          ),
                        ),
                ),
            ],
      ),
    );
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(child: GroupTitle(title)),
                ?trailing,
              ],
            ),
          ),
          CardList([
            head,
            if (rows.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(empty!, style: Ex.text(size: 14, color: kMuted)),
              )
            else
              for (final r in rows) row(r),
          ]),
        ],
      ),
    );
  }
}

/// Compact money for tiles: KES 4.1M, KES 526K, KES 26,500.
String cashShort(SchoolCtx s, int cents) {
  final v = cents / 100;
  if (v.abs() >= 1000000) return '${s.currency} ${(v / 1000000).toStringAsFixed(1)}M';
  if (v.abs() >= 100000) return '${s.currency} ${(v / 1000).round()}K';
  return '${s.currency} ${n(v.round())}';
}

/// Money in whole units for rows and sheets: KES 12,400.
String cash(SchoolCtx s, int? cents) {
  final v = (cents ?? 0) / 100;
  return '${s.currency} ${v == v.roundToDouble() ? n(v.round()) : n(v)}';
}

/// "7 Blue" from a stream id.
String streamLabel(Db db, Object? stream) {
  if (stream == null) return '';
  final r = db.first('SELECT s.name, g.name AS grade FROM streams s LEFT JOIN grades g ON g.id = s.grade WHERE s.id = ?', [stream is String ? bytesOf(stream) : stream]);
  if (r == null) return '';
  final g = (r['grade'] as String?) ?? '';
  final digits = RegExp(r'\d+').firstMatch(g)?.group(0);
  return '${digits ?? g} ${r['name']}'.trim();
}

/// The class a student is in now ("7 Blue"), or ''.
String studentClass(Db db, Object? student) {
  final r = db.first('SELECT stream FROM placements WHERE student = ? AND "left" IS NULL ORDER BY joined DESC LIMIT 1', [student]);
  return r == null ? '' : streamLabel(db, r['stream']);
}

String userName(Db db, Object? user) => (db.value('SELECT name FROM users WHERE id = ?', [user]) as String?) ?? 'Someone';

/// The term running now, else the latest one: (id bytes, name).
({Object? id, String name, int starts, int ends})? currentTerm(Db db) {
  final now = DateTime.now().millisecondsSinceEpoch;
  final r =
      db.first('SELECT id, name, starts, ends FROM terms WHERE starts <= ? ORDER BY starts DESC LIMIT 1', [now]) ??
      db.first('SELECT id, name, starts, ends FROM terms ORDER BY starts LIMIT 1');
  if (r == null) return null;
  return (id: r['id'], name: (r['name'] as String?) ?? 'This term', starts: (r['starts'] as int?) ?? 0, ends: (r['ends'] as int?) ?? 0);
}

/// "Today 13:05", "Yesterday 09:40", "9 Jan 14:00".
String when(int? ms) {
  if (ms == null || ms == 0) return '';
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  final now = DateTime.now();
  final days = DateTime(now.year, now.month, now.day).difference(DateTime(d.year, d.month, d.day)).inDays;
  if (days == 0) return 'today ${time(ms)}';
  if (days == 1) return 'yesterday ${time(ms)}';
  return '${shortDate(ms)} ${time(ms)}';
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _monthsLong = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

/// "9 Jan".
String shortDate(int? ms) {
  if (ms == null || ms == 0) return '';
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${d.day} ${_months[d.month - 1]}';
}

/// "20 January".
String longDate(int? ms) {
  if (ms == null || ms == 0) return '';
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${d.day} ${_monthsLong[d.month - 1]}';
}

/// "6 to 9 January".
String dateRange(int a, int b) {
  final x = DateTime.fromMillisecondsSinceEpoch(a), y = DateTime.fromMillisecondsSinceEpoch(b);
  if (x.year == y.year && x.month == y.month && x.day == y.day) return longDate(a);
  if (x.month == y.month) return '${x.day} to ${y.day} ${_monthsLong[y.month - 1]}';
  return '${longDate(a)} to ${longDate(b)}';
}

/// Names joined as "A, B and C".
String joinNames(List<String> names) => names.length <= 1 ? names.join() : '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';

/// One choice in a sheet: a card with a radio mark, title and a line under it.
class Choice extends StatelessWidget {
  const Choice({super.key, required this.title, this.meta, required this.selected, required this.onTap, this.check = false});
  final String title;
  final String? meta;
  final bool selected;
  final VoidCallback onTap;

  /// Shows a switch instead of a radio (several can be chosen).
  final bool check;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: selected ? Tint.teal.bg : Ex.white,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: selected ? Ex.tealInk : kCardBorder, width: selected ? 1.5 : 1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              if (!check) ...[
                Icon(selected ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: selected ? Ex.tealInk : Ex.faint, size: 22),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Ex.text(size: 15, weight: FontWeight.w600)),
                    if (meta != null && meta!.isNotEmpty) Text(meta!, style: Ex.text(size: 13, color: kMuted, height: 1.4)),
                  ],
                ),
              ),
              if (check) ...[const SizedBox(width: 12), ExSwitch(value: selected, onChanged: (_) => onTap())],
            ],
          ),
        ),
      ),
    ),
  );
}

/// Small heading inside a sheet or form ("Who is it for?").
class SubTitle extends StatelessWidget {
  const SubTitle(this.text, {super.key, this.top = 14});
  final String text;
  final double top;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top, bottom: 8),
    child: Text(
      text,
      style: Ex.text(size: 13, weight: FontWeight.w700, color: kMuted),
    ),
  );
}

/// A labelled form field with an optional hint under it.
class Field extends StatelessWidget {
  const Field({super.key, required this.label, required this.child, this.hint});
  final String label;
  final Widget child;
  final String? hint;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Ex.text(size: 13, weight: FontWeight.w600, color: kBody),
        ),
        const SizedBox(height: 6),
        child,
        if (hint != null) ...[const SizedBox(height: 4), Text(hint!, style: Ex.text(size: 12.5, color: kMuted))],
      ],
    ),
  );
}

/// A white input box.
InputDecoration box({String? hint, String? prefix}) => InputDecoration(
  hintText: hint,
  // Always shown (prefixText only shows once the field has focus, and leaves a gap before the hint).
  prefixIcon: prefix == null
      ? null
      : Padding(
          padding: const EdgeInsets.only(left: 12, right: 6),
          child: Text(prefix.trim(), style: Ex.text(size: 15, color: kMuted)),
        ),
  // a currency before the number sits close; an icon (search) keeps its usual room
  prefixIconConstraints: prefix == null ? const BoxConstraints(minWidth: 42, minHeight: 40) : const BoxConstraints(minWidth: 0, minHeight: 0),
  filled: true,
  fillColor: Ex.white,
  isDense: true,
  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(color: kCardBorder),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(color: kCardBorder),
  ),
);

/// A tappable field that shows a value and opens a picker.
class PickField extends StatelessWidget {
  const PickField({super.key, required this.value, this.onTap, this.onTapAt, this.placeholder = 'Choose', this.icon = Icons.unfold_more});
  final String? value;
  final String placeholder;

  /// What a tap does. [onTapAt] gets the context of the field itself, to hang a popover from (a date, a time).
  final VoidCallback? onTap;
  final void Function(BuildContext box)? onTapAt;
  final IconData icon;
  @override
  Widget build(BuildContext context) => ExField(text: value, hint: placeholder, trailing: icon, onTap: (box) => onTapAt != null ? onTapAt!(box) : onTap?.call());
}

/// One student found by the picker.
class StudentHit {
  const StudentHit(this.id, this.name, this.number, this.cls);
  final String id;
  final String name;
  final int number;
  final String cls;
  String get line => 'Adm $number${cls.isEmpty ? '' : ' · $cls'}';
}

List<StudentHit> findStudents(Db db, String q, {int limit = 30, String? only}) {
  final like = '%${q.trim()}%';
  return [
    for (final r in db.select(
      '''SELECT st.id, st.name, st.number, pl.stream FROM students st
         LEFT JOIN placements pl ON pl.student = st.id AND pl."left" IS NULL
         WHERE st.status = 0 AND (st.name LIKE ? OR CAST(st.number AS TEXT) LIKE ?)${only == null ? '' : ' AND $only'}
         GROUP BY st.id ORDER BY st.name LIMIT ?''',
      [like, like, limit],
    ))
      StudentHit(hexOf(r['id']), (r['name'] as String?) ?? '', (r['number'] as int?) ?? 0, streamLabel(db, r['stream'])),
  ];
}

/// Picks a student by name or admission number (bottom sheet / side panel).
Future<StudentHit?> pickStudent(BuildContext context, {String title = 'Choose a student', Set<String> exclude = const {}, String? only}) {
  final s = School.of(context);
  return sheet<StudentHit>(
    context,
    title: title,
    builder: (c) => _StudentSearch(db: s.db, exclude: exclude, only: only),
  );
}

class _StudentSearch extends StatefulWidget {
  const _StudentSearch({required this.db, required this.exclude, this.only});
  final Db db;
  final Set<String> exclude;
  final String? only;
  @override
  State<_StudentSearch> createState() => _StudentSearchState();
}

class _StudentSearchState extends State<_StudentSearch> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final hits = findStudents(widget.db, q, only: widget.only).where((h) => !widget.exclude.contains(h.id)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExSearchField(autofocus: isWide(context), onChanged: (v) => setState(() => q = v), hint: 'Name or admission number'),
        const SizedBox(height: 10),
        if (hits.isEmpty)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text('No student matches.', style: Ex.text(size: 14, color: kMuted)),
          ),
        for (final h in hits)
          Item(icon: Icons.person_outline, leading: Face(h.name, size: 34), title: h.name, meta: h.line, onTap: () => Navigator.of(context).pop(h)),
      ],
    );
  }
}

/// Asks before leaving a form with unsaved changes.
class LeaveGuard extends StatefulWidget {
  const LeaveGuard({super.key, required this.dirty, required this.child, this.what = 'What you typed will be lost.'});
  final bool dirty;
  final String what;
  final Widget child;
  @override
  State<LeaveGuard> createState() => _LeaveGuardState();
}

class _LeaveGuardState extends State<LeaveGuard> {
  bool _leaving = false;
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !widget.dirty || _leaving,
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop) return;
      final nav = Navigator.of(context);
      if (await confirm(context, title: 'Close without saving?', body: widget.what, yes: 'Discard', no: 'Keep', danger: true)) {
        setState(() => _leaving = true);
        WidgetsBinding.instance.addPostFrameCallback((_) => nav.pop());
      }
    },
    child: widget.child,
  );
}

/// The ids of rows as hex, from a query's first column.
List<String> hexes(Db db, String sql, [List<Object?> args = const []]) => [for (final r in db.select(sql, args)) hexOf(r.values.first)];

/// Development (START screens): a context inside the open school, so sheets and pages opened by
/// key can read `School.of`. The shell may hand over a context above the School widget.
BuildContext devCtx(BuildContext c) {
  if (School.maybeOf(c) != null) return c;
  BuildContext? found;
  void visit(Element e) {
    if (found != null) return;
    if (e.widget is School) {
      e.visitChildElements((x) => found ??= x);
      return;
    }
    e.visitChildElements(visit);
  }

  (c as Element).visitChildElements(visit);
  return found ?? c;
}

/// A small centred message with one button (things that cannot be done yet, and why).
Future<void> inform(BuildContext context, {required String title, required String body, String ok = 'OK'}) => openOnce(
  'inform:$title',
  () => showExDialog<void>(
    context: context,
    builder: (c) => ExDialog(
      title: Text(title),
      content: Text(body),
      actions: [FilledButton(onPressed: () => Navigator.pop(c), child: Text(ok))],
    ),
  ),
);

/// Full-width main button inside a sheet, with an optional second one under it.
class SheetButtons extends StatelessWidget {
  const SheetButtons({super.key, required this.primary, required this.onPrimary, this.secondary, this.onSecondary, this.danger = false});
  final String primary;
  final VoidCallback? onPrimary;
  final String? secondary;
  final VoidCallback? onSecondary;
  final bool danger;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), backgroundColor: danger ? Ex.redInk : null),
          onPressed: onPrimary,
          child: Text(primary),
        ),
        if (secondary != null) ...[
          const SizedBox(height: 8),
          OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: onSecondary,
            child: Text(secondary!),
          ),
        ],
      ],
    ),
  );
}

/// `openSheet` with the open school handed into the sheet: bottom sheets and side panels open on
/// the root navigator, above the School widget, so their content could not read `School.of`.
Future<T?> sheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
  String? action,
  Future<T?> Function(BuildContext)? onAction,
  bool danger = false,
}) {
  final ctx = School.of(context);
  return openSheet<T>(
    context,
    title: title,
    builder: (c) => School(
      ctx: ctx,
      child: Builder(builder: builder),
    ),
    action: action,
    onAction: onAction,
    danger: danger,
  );
}

/// A choice chip with clear on and off colours (the theme's selected chip is dark on dark).
class Toggle extends StatelessWidget {
  const Toggle(this.label, {super.key, required this.on, required this.onTap});
  final String label;
  final bool on;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: on ? Tint.teal.bg : Ex.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rad.chip), side: BorderSide(color: on ? Ex.tealInk : kCardBorder)),
    child: InkWell(
      borderRadius: BorderRadius.circular(Rad.chip),
      onTap: onTap,
      child: ConstrainedBox(
        // a touch target of at least 44 on a phone
        constraints: BoxConstraints(minHeight: isWide(context) ? 0 : 44),
        child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (on) ...[Icon(Icons.check, size: 16, color: Ex.tealInk), const SizedBox(width: 6)],
            Text(
              label,
              style: Ex.text(size: 14, weight: FontWeight.w600, color: on ? Ex.tealInk : kBody),
            ),
          ],
        ),
      ),
      ),
    ),
  );
}

/// Lays a child out as on a phone (stacked rows): for lists in the 360 px desktop rail, where the
/// desktop row (title, meta and right text side by side) has no room.
class Narrow extends StatelessWidget {
  const Narrow({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    if (!isWide(context)) return child;
    return MediaQuery(
      data: mq.copyWith(size: Size(Ex.wide - 1, mq.size.height)),
      child: child,
    );
  }
}

/// Keeps a desktop form to a readable width.
class FormWidth extends StatelessWidget {
  const FormWidth({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topLeft,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 680),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    ),
  );
}

/// Changes some columns of an existing row through `Local` (so a rejection undoes it). `Local.put`
/// alone inserts first, and SQLite refuses that insert when the row leaves out NOT NULL columns,
/// so the row is read and merged here. Missing rows are skipped.
void upd(Local l, Db db, String table, Map<String, Object?> row, {List<String> pk = const ['id']}) {
  final where = pk.map((k) => '"$k" = ?').join(' AND ');
  final before = db.first('SELECT * FROM "$table" WHERE $where', [for (final k in pk) row[k]]);
  if (before == null) return;
  l.put(table, {...before, ...row});
}
