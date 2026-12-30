// Shared pieces of the finance pages: asking the books (the school's ledger, over HTTP), a table whose numbers line up on the right, the period a page
// is about, a chart of income against spending, and the short words that explain accounting terms where they first show.
//
// The books are read from the school's server: the ledger, the trial balance and the reports are too long to keep on every phone. Everything a
// person records (payments, expenses, journals ...) is an ordinary action that works offline; only reading the books needs a connection, and the
// last answer is shown again when there is none.

import 'dart:async';
import 'dart:math' as math;

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:intl/intl.dart' show DateFormat;

import '../api.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';

/// The books over HTTP. [fake] stands in for the server in tests.
class Books {
  static Future<Map<String, Object?>> Function(String school, String what, Map<String, String> query)? fake;
  static final _last = <String, Map<String, Object?>>{};

  static String _key(String school, String what, Map<String, String> q) => '$school/$what?${(q.entries.toList()..sort((a, b) => a.key.compareTo(b.key))).map((e) => '${e.key}=${e.value}').join('&')}';

  /// What the school's books say for [what] (ledger, trial, dashboard ...). Throws the error the person should read.
  static Future<Map<String, Object?>> get(String school, String what, [Map<String, Object?> query = const {}]) async {
    final q = {for (final e in query.entries) if (e.value != null) e.key: '${e.value}'};
    final key = _key(school, what, q);
    final out = fake != null ? await fake!(school, what, q) : await api.c.get('/schools/$school/books/$what', q);
    return _last[key] = out;
  }

  /// The last answer seen for the same question, for when there is no connection.
  static Map<String, Object?>? last(String school, String what, [Map<String, Object?> query = const {}]) =>
      _last[_key(school, what, {for (final e in query.entries) if (e.value != null) e.key: '${e.value}'})];

  static void forget() => _last.clear();
}

/// Reads one page of the books and draws it. Shows the last answer (with a note) when there is no connection, and a Retry when it fails.
class BooksView extends StatefulWidget {
  const BooksView({super.key, required this.what, this.query = const {}, required this.builder, this.refresh = 0});
  final String what;
  final Map<String, Object?> query;
  final Widget Function(BuildContext context, Map<String, Object?> data) builder;

  /// Change this to ask again (a value that changes when the school's rows change).
  final Object refresh;
  @override
  State<BooksView> createState() => _BooksViewState();
}

class _BooksViewState extends State<BooksView> {
  Map<String, Object?>? _data;
  String? _error;
  bool _old = false;
  int _gen = 0;
  Timer? _later;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void didUpdateWidget(covariant BooksView old) {
    super.didUpdateWidget(old);
    if (old.what != widget.what || '${old.query}' != '${widget.query}') {
      _data = null;
      _load();
    } else if (old.refresh != widget.refresh) {
      // The school's rows changed: ask again shortly (a burst of changes is one question).
      _later?.cancel();
      _later = Timer(const Duration(milliseconds: 600), _load);
    }
  }

  @override
  void dispose() {
    _later?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final s = School.of(context), gen = ++_gen;
    try {
      final d = await Books.get(s.id, widget.what, widget.query);
      if (mounted && gen == _gen) setState(() => (_data = d, _error = null, _old = false));
    } catch (e) {
      if (!mounted || gen != _gen) return;
      final old = Books.last(s.id, widget.what, widget.query);
      setState(() => (_data = old ?? _data, _old = (old ?? _data) != null, _error = errorText(e)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    if (d == null) {
      if (_error != null) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 8),
          child: Column(children: [
            const Icon(LucideIcons.wifiOff, size: 30, color: kMuted),
            const SizedBox(height: 12),
            Text(_error!, textAlign: TextAlign.center, style: Ex.text(size: 14, color: kMuted, height: 1.4)),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _load, child: const Text('Try again')),
          ]),
        );
      }
      return const Padding(padding: EdgeInsets.symmetric(vertical: 60), child: Center(child: SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.5))));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_old)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Note('Showing what was read last. ${_error ?? 'There is no connection.'}', tint: Tint.amber),
        ),
      widget.builder(context, d),
    ]);
  }
}

/// A short line that says what an accounting word means, where it first shows.
class Explain extends StatelessWidget {
  const Explain(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 6, 4, 10),
    child: Text(text, style: Ex.text(size: 13, color: kMuted, height: 1.45)),
  );
}

int asInt(Object? v) => v is num ? v.toInt() : 0;
String asText(Object? v) => v == null ? '' : '$v';
List<Map<String, Object?>> asRows(Object? v) => [for (final r in (v as List? ?? const [])) (r as Map).cast<String, Object?>()];

/// A table whose first column is words and whose other columns are numbers lined up on the right, with a row of sums at the end.
class FinTable extends StatelessWidget {
  const FinTable({super.key, required this.heads, required this.rows, this.sums, this.onTap, this.wide = const [], this.strong = const {}});

  /// Column headings: the first is words, the others numbers.
  final List<String> heads;
  final List<List<String>> rows;
  final List<String>? sums;
  final void Function(int row)? onTap;

  /// Columns (other than the first) that may be wider.
  final List<int> wide;

  /// Rows drawn heavier (totals inside the list).
  final Set<int> strong;

  @override
  Widget build(BuildContext context) {
    final cols = heads.length;
    double w(int c) => c == 0 ? 0 : (wide.contains(c) ? 118 : 96);
    Widget cell(String t, int c, {bool head = false, bool bold = false}) {
      final style = head
          ? Ex.text(size: 11, color: kMuted, weight: FontWeight.w700)
          : Ex.text(size: 13.5, color: kBody, weight: bold ? FontWeight.w700 : FontWeight.w500, height: 1.3);
      final text = Text(head ? t.toUpperCase() : t, style: style, textAlign: c == 0 ? TextAlign.start : TextAlign.end, maxLines: c == 0 ? 3 : 1, overflow: TextOverflow.ellipsis);
      return c == 0 ? Expanded(child: text) : SizedBox(width: w(c), child: text);
    }

    Widget line(List<String> cells, {bool head = false, bool bold = false, VoidCallback? tap}) => InkWell(
      onTap: tap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: head || bold ? kCardBorder : kLine))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [for (var c = 0; c < cols; c++) cell(c < cells.length ? cells[c] : '', c, head: head, bold: bold)]),
      ),
    );
    // On a narrow screen the numbers need room: the table scrolls sideways rather than squeeze them.
    final need = 150 + (cols - 1) * 100.0;
    return LayoutBuilder(builder: (context, box) {
      final body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        line(heads, head: true),
        for (var i = 0; i < rows.length; i++) line(rows[i], bold: strong.contains(i), tap: onTap == null ? null : () => onTap!(i)),
        if (sums != null) Container(color: const Color(0xFFF8F9FB), child: line(sums!, bold: true)),
      ]);
      final card = Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: kCardBorder)),
        clipBehavior: Clip.antiAlias,
        child: body,
      );
      if (box.maxWidth >= need) return card;
      return SingleChildScrollView(scrollDirection: Axis.horizontal, child: SizedBox(width: need, child: card));
    });
  }
}

/// A period a page is about: from a day to a day (midnight UTC, both included), with its name.
class Period {
  const Period(this.name, this.from, this.to);
  final String name;
  final int from;
  final int to;
  @override
  bool operator ==(Object other) => other is Period && other.from == from && other.to == to;
  @override
  int get hashCode => Object.hash(from, to);
}

int dayOfMs(DateTime d) => DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch;

/// The periods worth offering: this month, last month, each term of this and last year, each year.
List<Period> periodChoices(dynamic db, DateTime now) {
  final out = <Period>[];
  final y = now.year, m = now.month;
  out.add(Period('This month', dayOfMs(DateTime(y, m, 1)), dayOfMs(DateTime(y, m + 1, 0))));
  out.add(Period('Last month', dayOfMs(DateTime(y, m - 1, 1)), dayOfMs(DateTime(y, m, 0))));
  for (final t in db.select('SELECT name, starts, ends FROM terms ORDER BY starts DESC LIMIT 6')) {
    out.add(Period(t['name'] as String, ((t['starts'] as int) ~/ 86400000) * 86400000, ((t['ends'] as int) ~/ 86400000) * 86400000));
  }
  out.add(Period('This year', dayOfMs(DateTime(y, 1, 1)), dayOfMs(DateTime(y, 12, 31))));
  out.add(Period('Last year', dayOfMs(DateTime(y - 1, 1, 1)), dayOfMs(DateTime(y - 1, 12, 31))));
  return out;
}

/// Chips to choose the period.
class PeriodBar extends StatelessWidget {
  const PeriodBar({super.key, required this.value, required this.onChanged, this.choices});
  final Period value;
  final ValueChanged<Period> onChanged;
  final List<Period>? choices;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final list = choices ?? periodChoices(s.db, DateTime.now());
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final p in list)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(p.name),
                selected: p == value,
                onSelected: (_) => onChanged(p),
                materialTapTargetSize: MaterialTapTargetSize.padded,
              ),
            ),
        ],
      ),
    );
  }
}

/// Day as 12 Mar 2026.
/// A day of the books (midnight, UTC): "14 Mar 2027", with no time of day.
String dayText(int? ms) => ms == null ? '' : DateFormat('d MMM y').format(DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true));

/// A chart of income against spending by month: two bars a month, with the figures under them. Scrolls sideways when there are many months, so it reads on a phone.
class MonthBars extends StatelessWidget {
  const MonthBars({super.key, required this.months, required this.cash});

  /// Rows with month (yyyymm), income and expense (cents).
  final List<Map<String, Object?>> months;
  final String Function(int?) cash;

  @override
  Widget build(BuildContext context) {
    if (months.isEmpty) return Padding(padding: const EdgeInsets.all(20), child: Center(child: Text('Nothing yet to draw.', style: Ex.text(size: 13, color: kMuted))));
    final top = months.fold<int>(1, (m, r) => math.max(m, math.max(asInt(r['income']), asInt(r['expense']))));
    const groupW = 74.0;
    return LayoutBuilder(builder: (context, box) {
      final width = math.max(box.maxWidth, months.length * groupW);
      final chart = SizedBox(
        width: width,
        height: 190,
        child: CustomPaint(painter: _BarsPainter(months, top), child: const SizedBox.expand()),
      );
      final labels = SizedBox(
        width: width,
        child: Row(children: [
          for (final r in months)
            Expanded(
              child: Column(children: [
                Text(_short(asInt(r['month'])), style: Ex.text(size: 11.5, color: kMuted, weight: FontWeight.w600)),
                Text(cash(asInt(r['income'])), style: Ex.text(size: 10.5, color: const Color(0xFF00695C)), maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(cash(asInt(r['expense'])), style: Ex.text(size: 10.5, color: const Color(0xFF8A5300)), maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
            ),
        ]),
      );
      final body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [chart, const SizedBox(height: 6), labels]);
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          _dot(const Color(0xFF00897B), 'Money in'),
          const SizedBox(width: 16),
          _dot(const Color(0xFFE59A22), 'Spent'),
        ]),
        const SizedBox(height: 10),
        box.maxWidth >= months.length * groupW ? body : SingleChildScrollView(scrollDirection: Axis.horizontal, child: body),
      ]);
    });
  }

  Widget _dot(Color c, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 10, height: 10, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
    const SizedBox(width: 6),
    Text(t, style: Ex.text(size: 12, color: kMuted)),
  ]);

  String _short(int m) => '${const ['', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][m % 100 == 0 ? 0 : m % 100]} ${(m ~/ 100) % 100}';
}

class _BarsPainter extends CustomPainter {
  _BarsPainter(this.months, this.top);
  final List<Map<String, Object?>> months;
  final int top;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()..color = kLine..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = size.height - (size.height - 8) * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
    final w = size.width / months.length;
    final inPaint = Paint()..color = const Color(0xFF00897B), outPaint = Paint()..color = const Color(0xFFE59A22);
    for (var i = 0; i < months.length; i++) {
      final a = asInt(months[i]['income']), e = asInt(months[i]['expense']);
      double h(int v) => v <= 0 ? 0 : math.max(2, (size.height - 8) * v / top);
      final bw = math.min(22.0, w / 3);
      final cx = w * i + w / 2;
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - bw - 2, size.height - h(a), bw, h(a)), const Radius.circular(4)), inPaint);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx + 2, size.height - h(e), bw, h(e)), const Radius.circular(4)), outPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _BarsPainter old) => old.top != top || old.months != months;
}

/// A big number with its label, the tile of a dashboard. Tapping opens the list behind it.
class Figure extends StatelessWidget {
  const Figure({super.key, required this.label, required this.value, this.hint, this.tint = Tint.ink, this.onTap});
  final String label;
  final String value;
  final String? hint;
  final Tint tint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: Container(
      constraints: const BoxConstraints(minHeight: 88, minWidth: 140),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: kCardBorder)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(label, style: Ex.text(size: 12, color: kMuted, weight: FontWeight.w600)),
        const SizedBox(height: 4),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: Ex.heading(size: 20, color: tint.fg))),
        if (hint != null) ...[const SizedBox(height: 2), Text(hint!, style: Ex.text(size: 11.5, color: kMuted), maxLines: 2, overflow: TextOverflow.ellipsis)],
      ]),
    ),
  );
}

/// A wrap of [Figure]s that is two across on a phone and as many as fit on a wide screen.
class Figures extends StatelessWidget {
  const Figures({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final per = box.maxWidth >= 900 ? 4 : box.maxWidth >= 560 ? 3 : 2;
    final w = (box.maxWidth - (per - 1) * 10) / per;
    return Wrap(spacing: 10, runSpacing: 10, children: [for (final c in children) SizedBox(width: w, child: c)]);
  });
}

/// A switch row for settings: a word, a line under it, and the switch.
Item switchRow({required IconData icon, required String title, String? meta, required bool value, required ValueChanged<bool>? onChanged, Tint tint = Tint.muted}) =>
    Item(icon: icon, tint: tint, title: title, meta: meta, trailing: Switch(value: value, onChanged: onChanged));

/// An icon button with its tip, 44 px square at least.
Widget tipButton(String tip, IconData icon, VoidCallback? onTap, {bool danger = false}) => SizedBox(width: 44, height: 44, child: Center(child: Tip(icon: icon, label: tip, onPressed: onTap, danger: danger)));

/// The words of a payment's method.
const methodNames = ['Cash', 'M-Pesa', 'Bank deposit', 'Cheque', 'Card', 'Other'];

/// Cents typed as a number of the currency ("1,250.50" or "1250") -> whole cents; null when it is not a number.
int? centsFrom(String? text) {
  final t = (text ?? '').replaceAll(',', '').replaceAll(' ', '').trim();
  if (t.isEmpty) return null;
  final m = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(t);
  if (m == null) return null;
  return int.parse(m.group(1)!) * 100 + (m.group(2) == null ? 0 : int.parse(m.group(2)!.padRight(2, '0')));
}

/// Cents as a plain decimal number for a CSV or a field ("1250.50").
String plainMoney(int cents) => '${cents < 0 ? '-' : ''}${cents.abs() ~/ 100}.${(cents.abs() % 100).toString().padLeft(2, '0')}';

/// The places inside a child of Finance, as tabs with one-word names. [at] is a place asked for from outside (a link): it is opened when it changes.
class Subs extends StatefulWidget {
  const Subs({super.key, required this.items, required this.build, this.start, this.top});
  final List<(String, String)> items;
  final Widget Function(BuildContext context, String key) build;
  final String? start;

  /// Under the tabs, above the page (the buttons of the page).
  final Widget Function(BuildContext context, String key)? top;
  @override
  State<Subs> createState() => _SubsState();
}

class _SubsState extends State<Subs> {
  late String _key = widget.items.any((i) => i.$1 == widget.start) ? widget.start! : widget.items.first.$1;

  @override
  void didUpdateWidget(covariant Subs old) {
    super.didUpdateWidget(old);
    if (old.start != widget.start && widget.items.any((i) => i.$1 == widget.start)) _key = widget.start!;
  }

  @override
  Widget build(BuildContext context) {
    final key = widget.items.any((i) => i.$1 == _key) ? _key : widget.items.first.$1;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (widget.items.length > 1) Segments<String>(items: widget.items, value: key, onChanged: (v) => setState(() => _key = v)),
      if (widget.items.length > 1) const SizedBox(height: 12),
      if (widget.top != null) widget.top!(context, key),
      TabBody(id: key, child: widget.build(context, key)),
    ]);
  }
}

/// The buttons of a page: one filled (the main thing to do) and the others outlined, 44 px tall.
class ActionBar extends StatelessWidget {
  const ActionBar({super.key, required this.actions});

  /// (label, icon, run, main). Null run = not offered.
  final List<(String, IconData, VoidCallback?, bool)?> actions;
  @override
  Widget build(BuildContext context) {
    final list = [for (final a in actions) if (a != null && a.$3 != null) a];
    if (list.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Wrap(spacing: 8, runSpacing: 8, children: [
        for (final a in list)
          a.$4
              ? FilledButton.icon(onPressed: a.$3, icon: Icon(a.$2, size: 18), label: Text(a.$1), style: FilledButton.styleFrom(minimumSize: const Size(44, 44)))
              : OutlinedButton.icon(onPressed: a.$3, icon: Icon(a.$2, size: 18), label: Text(a.$1), style: OutlinedButton.styleFrom(minimumSize: const Size(44, 44))),
      ]),
    );
  }
}

/// Says in words what a person is about to do, with the amount and the names, and asks. True when they agree.
Future<bool> sure(BuildContext context, {required String title, required String body, required String yes, bool danger = false}) => confirm(context, title: title, body: body, yes: yes, danger: danger);
