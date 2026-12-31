// Administration > History of changes (audit.view): every change the school engine accepted, newest
// first, read over HTTP from GET /schools/{id}/audit (the device never holds the audit table). The
// engine reads months past the first year from storage through the same route, so paging back simply
// keeps going. Filters (person, area, dates) sit behind the filter icon; the download icon saves the
// chosen dates as CSV (audit.export, GET /schools/{id}/audit/export).

import 'dart:convert';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../api.dart';
import '../env.dart';
import '../data/catalogue.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../ui/summary.dart' show streamName;
import 'office_a_common.dart';
import 'office_b_common.dart';

const _day = 86400000;

/// One accepted change.
class AuditEntry {
  AuditEntry(this.j);
  final Json j;
  String get id => '${j['id']}';
  int? get resource => (j['resource'] as num?)?.toInt();
  int? get action => (j['action'] as num?)?.toInt();
  String? get row => j['row'] as String?;
  String? get user => j['user'] as String?;
  int get created => (j['created'] as num?)?.toInt() ?? 0;
  Object? get before => j['before'];
  Object? get after => j['after'];
}

class AuditPage extends StatefulWidget {
  const AuditPage({super.key});
  @override
  State<AuditPage> createState() => _AuditPageState();
}

class _AuditPageState extends State<AuditPage> {
  final _items = <AuditEntry>[];
  String? _next;
  bool _loading = false;
  bool _done = false;
  String? _error;

  // filters
  String? _user;
  String? _resource;
  DateTimeRange? _range;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // first open, and again once the connection is back after a failed load
    if (_items.isEmpty && !_loading && !_done && (_error == null || School.of(context).sync.online)) _load();
  }

  Map<String, Object?> _query() => {
    'user': ?_user,
    if (_resource != null) 'resource': '${Catalogue.current?.table(_resource!)?.id ?? ''}',
    if (_range != null) 'from': '${DateTime(_range!.start.year, _range!.start.month, _range!.start.day).millisecondsSinceEpoch}',
    if (_range != null) 'to': '${DateTime(_range!.end.year, _range!.end.month, _range!.end.day).millisecondsSinceEpoch + _day - 1}',
  };

  Future<void> _load({bool reset = false}) async {
    final s = School.of(context);
    if (reset) {
      _items.clear();
      _next = null;
      _done = false;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final j = demoMode ? _demoAudit(s.db, _next) : await api.audit(s.id, {..._query(), 'before': ?_next, 'limit': '50'});
      if (!mounted) return;
      setState(() {
        _items.addAll([for (final x in (j['items'] as List? ?? const [])) AuditEntry(Map<String, dynamic>.from(x as Map))]);
        _next = j['next'] as String?;
        _done = _next == null;
      });
    } on ApiError catch (e) {
      if (mounted) setState(() => _error = e.status == 0 ? 'You are offline. The history needs a connection.' : e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'The history could not be loaded.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  int get _active => (_user != null ? 1 : 0) + (_resource != null ? 1 : 0) + (_range != null ? 1 : 0);

  Future<void> _filter() async {
    final s = School.of(context);
    final people = [
      for (final r in s.db.select('SELECT DISTINCT u.id, u.name FROM users u JOIN memberships m ON m.user = u.id ORDER BY u.name'))
        (hexOf(r['id']), (r['name'] as String?) ?? 'Someone', null as String?),
    ];
    final areas = [
      for (final r in Catalogue.current?.resources ?? const <ResourceDef>[])
        if (r.actions.any((a) => !a.read)) (r.table, resourceLabel(r.table), null as String?),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    final what = await pickOne<String>(
      context,
      title: 'Filter the history',
      options: [
        ('user', 'Person', _user == null ? 'Anyone' : _name(s.db, _user)),
        ('resource', 'Area', _resource == null ? 'Everything' : resourceLabel(_resource!)),
        ('dates', 'Dates', _range == null ? 'Any time' : '${date(_range!.start.millisecondsSinceEpoch)} to ${date(_range!.end.millisecondsSinceEpoch)}'),
        if (_active > 0) ('clear', 'Clear filters', null),
      ],
    );
    if (what == null || !mounted) return;
    switch (what) {
      case 'user':
        final u = await pickOne<String>(context, title: 'Changes by', options: people);
        if (u == null) return;
        _user = u;
      case 'resource':
        final r = await pickOne<String>(context, title: 'Changes to', options: areas);
        if (r == null) return;
        _resource = r;
      case 'dates':
        final now = DateTime.now();
        final r = await pickDateRange(context, title: 'Dates', first: DateTime(now.year - 6), last: now, initial: _range);
        if (r == null) return;
        _range = r;
      case 'clear':
        _user = _resource = null;
        _range = null;
    }
    _load(reset: true);
  }

  Future<void> _export() async {
    final s = School.of(context);
    final now = DateTime.now();
    final r = _range ?? DateTimeRange(start: DateTime(now.year, now.month, now.day).subtract(const Duration(days: 30)), end: now);
    final from = DateTime(r.start.year, r.start.month, r.start.day).millisecondsSinceEpoch;
    final to = DateTime(r.end.year, r.end.month, r.end.day).millisecondsSinceEpoch + _day - 1;
    try {
      final bytes = await api.auditExport(s.id, from, to);
      final name = 'history-${DateFormat('yyyy-MM-dd').format(r.start)}-to-${DateFormat('yyyy-MM-dd').format(r.end)}.csv';
      final path = await FilePicker.platform.saveFile(dialogTitle: 'Save the history', fileName: name, type: FileType.custom, allowedExtensions: const ['csv'], bytes: bytes);
      if (path != null) toast('Saved $name.');
    } on ApiError catch (e) {
      toast(e.status == 0 ? 'You are offline. Exporting needs a connection.' : e.message, bad: true);
    } catch (_) {
      toast('The history could not be saved.', bad: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final canExport = s.access.anywhere('audit', 'export');
    final chips = [
      if (_user != null)
        ExChip(
          label: _name(s.db, _user),
          selected: true,
          onDeleted: () {
            _user = null;
            _load(reset: true);
          },
        ),
      if (_resource != null)
        ExChip(
          label: resourceLabel(_resource!),
          selected: true,
          onDeleted: () {
            _resource = null;
            _load(reset: true);
          },
        ),
      if (_range != null)
        ExChip(
          label: '${date(_range!.start.millisecondsSinceEpoch)} to ${date(_range!.end.millisecondsSinceEpoch)}',
          selected: true,
          onDeleted: () {
            _range = null;
            _load(reset: true);
          },
        ),
    ];
    // newest first, grouped by day
    final byDay = <int, List<AuditEntry>>{};
    for (final e in _items) {
      final d = DateTime.fromMillisecondsSinceEpoch(e.created);
      byDay.putIfAbsent(DateTime(d.year, d.month, d.day).millisecondsSinceEpoch, () => []).add(e);
    }
    return AreaPage(
      title: 'History of changes',
      tools: [
        IconButton.outlined(
          tooltip: 'Filter',
          onPressed: _filter,
          icon: Badge(isLabelVisible: _active > 0, label: Text('$_active'), backgroundColor: Ex.tealInk, child: const Icon(LucideIcons.listFilter, size: 20)),
        ),
        if (canExport) IconButton.outlined(tooltip: 'Save as a spreadsheet (CSV)', onPressed: _export, icon: const Icon(LucideIcons.download, size: 20)),
      ],
      children: [
        if (chips.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Wrap(spacing: 8, runSpacing: 8, children: chips),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 18),
            child: Note(_error!, tint: Tint.amber),
          ),
        if (_items.isEmpty && !_loading && _error == null)
          _active > 0
              ? const EmptyPage(icon: Icons.history, title: 'Nothing matches', body: 'No change matches these filters.')
              : const EmptyPage(icon: Icons.history, title: 'No changes yet', body: 'Every change anyone makes at this school is listed here, newest first.'),
        for (final d in byDay.entries) Group(title: longDayWord(d.key), top: 18, children: [for (final e in d.value) _row(context, s, e)]),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: ExSpinner(strokeWidth: 3)),
          ),
        if (!_loading && !_done && _items.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Center(
              child: TextButton(onPressed: _load, child: const Text('Older')),
            ),
          ),
      ],
    );
  }

  Widget _row(BuildContext context, SchoolCtx s, AuditEntry e) {
    final res = e.resource == null ? null : Catalogue.current?.id(e.resource!);
    final act = e.action == null || e.action == 255 ? null : res?.actionId(e.action!);
    final table = res?.table;
    final what = auditWhat(res, act, e.action);
    final row = table == null || e.row == null ? null : rowName(s.db, table, e.row!);
    return Item(
      icon: table == null ? Icons.history : tableIcon(table),
      tint: e.action == 255 ? Tint.muted : Tint.ink,
      title: [what, ?row].join(' · '),
      meta: '${e.user == null ? 'The school' : _name(s.db, e.user)} · ${DateFormat('HH:mm').format(DateTime.fromMillisecondsSinceEpoch(e.created))}',
      onTap: () => openAuditEntry(context, e, what, row),
    );
  }
}

String _name(Db db, String? user) {
  if (user == null) return 'Someone';
  try {
    return (db.value('SELECT name FROM users WHERE id = ?', [bytesOf(user)]) as String?) ?? 'Someone no longer here';
  } catch (_) {
    return 'Someone';
  }
}

/// "Record payment · Payments", or "Note · Payments" for a file or payment-hook note (action 255).
String auditWhat(ResourceDef? res, ActionDef? act, int? action) {
  final area = res == null ? 'Something' : resourceLabel(res.table);
  if (action == 255) return '$area · note';
  if (act == null) return area;
  return '${act.label} · ${area.toLowerCase()}';
}

/// The changed row's name when the device holds it (a student, a class, a fee structure…).
String? rowName(Db db, String table, String row) {
  if (table == 'streams') {
    try {
      return db.first('SELECT id FROM streams WHERE id = ?', [bytesOf(row)]) == null ? null : streamName(db, row);
    } catch (_) {
      return null;
    }
  }
  for (final col in const ['name', 'title']) {
    try {
      final v = db.value('SELECT "$col" FROM "$table" WHERE id = ?', [bytesOf(row)]);
      if (v is String && v.isNotEmpty) return v;
    } catch (_) {
      // no such column or table on this device
    }
  }
  return null;
}

String longDayWord(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  final today = DateTime.now();
  final t = DateTime(today.year, today.month, today.day);
  if (d == t) return 'Today';
  if (d == t.subtract(const Duration(days: 1))) return 'Yesterday';
  return DateFormat(d.year == t.year ? 'EEEE d MMMM' : 'EEEE d MMMM y').format(d);
}

/// One change in full: who, when, what was there before and what was sent.
Future<void> openAuditEntry(BuildContext context, AuditEntry e, String what, String? row) {
  final s = School.of(context);
  Widget values(String title, Object? v) {
    final lines = <(String, String)>[];
    void add(String prefix, Object? x) {
      if (x is Map) {
        for (final k in x.keys) {
          add(prefix.isEmpty ? '$k' : '$prefix.$k', x[k]);
        }
      } else if (x is List && x.isNotEmpty && x.first is Map) {
        for (var i = 0; i < x.length; i++) {
          add(x.length == 1 ? prefix : '$prefix ${i + 1}', x[i]);
        }
      } else {
        lines.add((prefix.isEmpty ? 'value' : prefix, x is String ? x : jsonEncode(x)));
      }
    }

    add('', v);
    return Group(
      title: title,
      empty: 'Nothing recorded.',
      children: [
        for (final l in lines)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 120,
                  child: Text(l.$1, style: Ex.text(size: 13, color: kMuted)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SelectableText(l.$2, style: Ex.text(size: 13.5, color: kBody)),
                ),
              ],
            ),
          ),
      ],
    );
  }

  return openSheet<void>(
    context,
    title: what,
    builder: (c) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          [?row, e.user == null ? 'By the school' : 'By ${_name(s.db, e.user)}', DateFormat('d MMMM y, HH:mm').format(DateTime.fromMillisecondsSinceEpoch(e.created))].join(' · '),
          style: Ex.text(size: 14, color: kMuted),
        ),
        if (e.before != null) values('Before', e.before),
        values(e.action == 255 ? 'Note' : 'What was sent', e.after),
      ],
    ),
  );
}

/// Sample history for the demo (no engine): recent changes by the demo's staff.
Json _demoAudit(Db db, String? before) {
  final cat = Catalogue.current;
  final users = [for (final r in db.select('SELECT u.id FROM users u JOIN memberships m ON m.user = u.id LIMIT 6')) hexOf(r['id'])];
  final students = db.select('SELECT id, name FROM students ORDER BY name LIMIT 12');
  if (cat == null || users.isEmpty || students.isEmpty) return {'items': [], 'next': null};
  const kinds = [
    ('payments', 'cash'),
    ('registers', 'take'),
    ('invoices', 'send'),
    ('students', 'edit'),
    ('guardians', 'link'),
    ('visits', 'add'),
    ('terms', 'edit'),
    ('results', 'mark'),
  ];
  final start = before == null ? 0 : int.parse(before);
  final now = DateTime.now().millisecondsSinceEpoch;
  final items = <Json>[];
  for (var i = start; i < start + 24 && i < 60; i++) {
    final k = kinds[i % kinds.length];
    final r = cat.table(k.$1);
    final a = r?.action(k.$2) ?? r?.actions.where((x) => !x.read).firstOrNull;
    if (r == null || a == null) continue;
    final st = students[i % students.length];
    items.add({
      'id': '${i + 1}',
      'resource': r.id,
      'action': a.id,
      'row': k.$1 == 'students' ? hexOf(st['id']) : null,
      'user': users[i % users.length],
      'created': now - i * 2 * 3600000 - (i % 5) * 600000,
      'before': k.$1 == 'students'
          ? [
              {'name': st['name'], 'born': null},
            ]
          : null,
      'after': k.$1 == 'payments' ? {'student': st['name'], 'amount': 250000 + i * 1000, 'reference': 'RCP${4100 + i}'} : {'student': st['name']},
    });
  }
  return {'items': items, 'next': start + 24 < 60 ? '${start + 24}' : null};
}
