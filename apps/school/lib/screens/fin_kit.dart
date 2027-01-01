// Shared pieces of the finance pages: asking the books (the school's ledger, over HTTP), a table whose numbers line up on the right, the period a page
// is about, a chart of income against spending, and the short words that explain accounting terms where they first show.
//
// The books are added up on the school's server: the whole ledger is too long to keep on every phone. Everything a person records (payments,
// expenses, journals ...) is an ordinary action that works offline. What the books last said is kept in the school's file on this device, so
// a page opens on it at once, is read again quietly, and still shows with no connection. Opening Finance reads its main pages ahead.

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:intl/intl.dart' show DateFormat;

import '../api.dart';
import '../finance/books_keeper.dart';
import '../data/db.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import '../ui/scope.dart';

/// What the books said once, and when.
typedef KeptAnswer = ({Map<String, Object?> data, int at});

/// The books over HTTP, and what they last said, kept in the school's file (it goes with the file at sign out and with a reset from the
/// school). [fake] stands in for the server in tests.
class Books {
  static Future<Map<String, Object?>> Function(String school, String what, Map<String, String> query)? fake;

  /// How many answers are kept: the ones read longest ago go first.
  static const most = 150;

  /// An answer longer than this is not kept.
  static const longest = 3 << 20;

  static Map<String, String> _query(Map<String, Object?> query) => {for (final e in query.entries) if (e.value != null) e.key: '${e.value}'};
  static String _key(String what, Map<String, String> q) => '$what?${(q.entries.toList()..sort((a, b) => a.key.compareTo(b.key))).map((e) => '${e.key}=${e.value}').join('&')}';

  /// What the school's books say now for [what] (ledger, trial, dashboard ...). Throws the error the person should read. With [keep] the
  /// answer is kept for the next time.
  static Future<Map<String, Object?>> get(String school, String what, [Map<String, Object?> query = const {}, Db? keep]) async {
    final q = _query(query);
    // what this device can work out from its own copy of the books is answered here, first, online or not
    if (keep != null) {
      final own = BooksKeeper.localAnswer(school, keep, what, q);
      if (own != null) return own;
    }
    try {
      final out = fake != null ? await fake!(school, what, q) : await api.c.get('/schools/$school/books/$what', q);
      if (keep != null) _keep(keep, _key(what, q), out);
      return out;
    } on ApiError catch (e) {
      // no longer allowed to read it, or it is gone: what was kept goes too
      if (keep != null && (e.status == 403 || e.status == 404)) _drop(keep, _key(what, q));
      rethrow;
    }
  }

  /// The last answer to the same question, or null.
  static KeptAnswer? kept(Db db, String what, [Map<String, Object?> query = const {}]) {
    try {
      if (!db.hasTable('books_kept')) return null;
      final r = db.first('SELECT body, at FROM books_kept WHERE k = ?', [_key(what, _query(query))]);
      return r == null ? null : (data: (jsonDecode(r['body'] as String) as Map).cast<String, Object?>(), at: r['at'] as int);
    } catch (_) {
      return null;
    }
  }

  static void _keep(Db db, String key, Map<String, Object?> data) {
    try {
      final body = jsonEncode(data);
      if (body.length > longest) return;
      db.execute('CREATE TABLE IF NOT EXISTS books_kept (k TEXT PRIMARY KEY, body TEXT NOT NULL, at INTEGER NOT NULL)');
      db.execute('INSERT OR REPLACE INTO books_kept (k, body, at) VALUES (?, ?, ?)', [key, body, DateTime.now().millisecondsSinceEpoch]);
      db.execute('DELETE FROM books_kept WHERE k NOT IN (SELECT k FROM books_kept ORDER BY at DESC, k LIMIT $most)');
    } catch (_) {
      // keeping it is a convenience (no room left, or the school was closed meanwhile)
    }
  }

  static void _drop(Db db, String key) {
    try {
      if (db.hasTable('books_kept')) db.execute('DELETE FROM books_kept WHERE k = ?', [key]);
    } catch (_) {}
  }

  static final _ahead = <String, int>{};

  /// Reads the main pages of Finance one after the other, so that they open at once and without a connection later. At most every ten
  /// minutes for a school; what fails is read when it is opened.
  static Future<void> readAhead(SchoolCtx s, List<(String, Map<String, Object?>)> pages) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (!s.sync.onlineNow.value || now - (_ahead[s.id] ?? 0) < 600000) return;
    _ahead[s.id] = now;
    for (final (what, q) in pages) {
      if (now - (kept(s.db, what, q)?.at ?? 0) < 600000) continue;
      try {
        await get(s.id, what, q, s.db);
      } catch (e) {
        if (e is! ApiError || e.status == 0) {
          _ahead.remove(s.id);
          return;
        }
      }
    }
  }

  /// Lets [readAhead] run again (tests).
  static void forgetAhead() => _ahead.clear();
}

/// Says that figures were read earlier, when they could not be read now.
class KeptNote extends StatelessWidget {
  const KeptNote({super.key, required this.at, this.error});
  final int at;
  final String? error;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Note('As read ${dateTime(at)}. What was recorded since is added when it can be read again. ${error ?? 'There is no connection.'}', tint: Tint.amber),
  );
}

/// Reads one page of the books and draws it: at once what it said last (kept on this device), then what it says now. A note tells when it
/// could not be read now, and there is a Try again when nothing was kept.
class BooksView extends StatefulWidget {
  const BooksView({super.key, required this.what, this.query = const {}, required this.builder, this.refresh = 0, this.live = false});
  final String what;
  final Map<String, Object?> query;
  final Widget Function(BuildContext context, Map<String, Object?> data) builder;

  /// Change this to ask again (a value that changes when the school's rows change).
  final Object refresh;

  /// A page people work on (matching a bank statement): what was kept shows only when it cannot be read now.
  final bool live;
  @override
  State<BooksView> createState() => _BooksViewState();
}

class _BooksViewState extends State<BooksView> {
  Map<String, Object?>? _data;
  int _at = 0;
  String? _error;
  int _gen = 0;
  Timer? _later;
  bool? _online;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final online = School.of(context).sync.onlineNow.value, before = _online;
    _online = online;
    if (before == null) {
      if (!widget.live) _show();
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    } else if (online && !before && _error != null) {
      // the connection is back
      _soon();
    }
  }

  @override
  void didUpdateWidget(covariant BooksView old) {
    super.didUpdateWidget(old);
    if (old.what != widget.what || '${old.query}' != '${widget.query}') {
      _data = null;
      _error = null;
      if (!widget.live) _show();
      _load();
    } else if (old.refresh != widget.refresh) {
      // The school's rows changed: ask again shortly (a burst of changes is one question).
      _soon();
    }
  }

  @override
  void dispose() {
    _later?.cancel();
    super.dispose();
  }

  void _soon() {
    _later?.cancel();
    _later = Timer(const Duration(milliseconds: 600), _load);
  }

  /// What was kept, if anything.
  void _show() {
    final k = Books.kept(School.of(context).db, widget.what, widget.query);
    if (k != null) (_data = k.data, _at = k.at);
  }

  Future<void> _load() async {
    if (!mounted) return;
    final s = School.of(context), gen = ++_gen;
    BooksKeeper.watch(s);
    try {
      final d = await Books.get(s.id, widget.what, widget.query, s.db);
      if (mounted && gen == _gen) setState(() => (_data = d, _at = DateTime.now().millisecondsSinceEpoch, _error = null));
    } catch (e) {
      if (!mounted || gen != _gen) return;
      setState(() {
        _error = errorText(e);
        if (e is ApiError && (e.status == 403 || e.status == 404)) {
          _data = null;
        } else if (_data == null) {
          _show();
        }
      });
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
      return const Padding(padding: EdgeInsets.symmetric(vertical: 60), child: Center(child: SizedBox(width: 26, height: 26, child: ExSpinner(strokeWidth: 2.5))));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_error != null) KeptNote(at: _at, error: _error),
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

/// A day of the books (midnight UTC, in ms) as a field that opens the app's calendar; [future] lets a day after today be chosen.
class DayField extends StatelessWidget {
  const DayField({super.key, required this.ms, required this.onChanged, this.label = 'Date', this.future = false});
  final int ms;
  final ValueChanged<int> onChanged;
  final String label;
  final bool future;
  @override
  Widget build(BuildContext context) {
    final u = DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
    final now = DateTime.now();
    return ExDateField(
      label: label,
      showLabel: false,
      value: DateTime(u.year, u.month, u.day),
      first: DateTime(2000),
      last: future ? DateTime(now.year + 1, now.month, now.day) : DateTime(now.year, now.month, now.day),
      onChanged: (d) => onChanged(dayOfMs(d)),
    );
  }
}

/// A one-of select of (value, words) pairs for the finance forms; the label is drawn by the form's own [Field].
Widget pickOf<T>({required String label, required T? value, required List<(T, String)> items, required ValueChanged<T?> onChanged, String? hint, String? clear, Key? key}) => ExSelect<T>(
  key: key,
  label: label,
  showLabel: false,
  hint: hint,
  value: value,
  clearLabel: clear,
  choices: [for (final (v, w) in items) ExChoice<T>(v, w)],
  onChanged: onChanged,
);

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
              child: ExChip(label: p.name, selected: p == value, onTap: () => onChanged(p)),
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
    Item(icon: icon, tint: tint, title: title, meta: meta, trailing: ExSwitch(value: value, onChanged: onChanged));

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
    final top = widget.top?.call(context, key);
    // The buttons of the page that make something (an expense, an account, an order ...) are icon buttons with a tooltip in the tabs row, at
    // the far right, as in the other sections; on a phone the main one is the floating +. Words stay only on buttons that move money.
    final list = top is ActionBar ? [for (final a in top.actions) if (a != null && a.$3 != null) a] : const <(String, IconData, VoidCallback?, bool)>[];
    final hoist = top is ActionBar;
    final wide = isWide(context);
    final icons = [for (final a in list) if (!_wordy.contains(a.$1)) a];
    final words = [for (final a in list) if (_wordy.contains(a.$1)) a];
    final main = icons.where((a) => a.$4).firstOrNull;
    final few = widget.items.length <= 2;
    final body = TabBody(id: key, child: widget.build(context, key));
    final tabs = widget.items.length > 1 ? Segments<String>(items: widget.items, value: key, onChanged: (v) => setState(() => _key = v)) : null;
    if (!hoist && tabs == null) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [?top, body]);
    return ListPage(
      tabs: tabs,
      tools: [
        for (final a in icons) if (a != main) Tip(icon: a.$2, label: a.$1, onPressed: a.$3),
        if (wide) for (final a in words) _wordButton(a),
      ],
      add: main == null ? null : AddAction(main.$1, main.$3, icon: main.$2),
      addIsTab: few,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ?(!hoist ? top : null),
        if (!wide && words.isNotEmpty) ActionBar(actions: words),
        body,
      ]),
    );
  }

  Widget _wordButton((String, IconData, VoidCallback?, bool) a) => a.$4
      ? FilledButton.icon(onPressed: a.$3, icon: Icon(a.$2, size: 18), label: Text(a.$1))
      : OutlinedButton.icon(onPressed: a.$3, icon: Icon(a.$2, size: 18), label: Text(a.$1));
}

/// Buttons that keep their words: they move money or close the books, where an icon would not say enough.
const _wordy = {'Record a payment', 'Record several', 'Record money received', 'Record a sponsor\'s payment', 'Ask for a refund', 'Move money', 'Top up petty cash', 'Close a month or term'};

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
