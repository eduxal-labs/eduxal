// The open "only where" builder's choices for one resource: GET /schools/catalogue/wheres/{name}
// (public, the same for every school) answers each relationship the resource can reach and up to
// 8 routes to it, shortest first. Answers are kept on the device (user store kv, "wheres:{name}")
// so the picker works offline once fetched; in demo mode a bundled fixture stands in.

import 'dart:convert';

import 'catalogue.dart';
import 'wheres_demo.dart';

/// One way from the resource to what the relationship is about.
class WhereRoute {
  const WhereRoute(this.path, this.label, this.links);

  /// Sent as permissions.add `path`: "student>students@guardians.user.student".
  final String path;

  /// The school's words for it ("its student, then I am guardian of a student").
  final String label;
  final int links;
}

/// A relationship the resource can reach ("I am guardian of a student") and the routes to it.
class Where {
  const Where(this.relationship, this.name, this.of, this.ofName, this.label, this.routes);
  final String relationship;
  final String name;
  final int of;
  final String ofName;
  final String label;
  final List<WhereRoute> routes;
}

/// Reads the endpoint's answer: `{wheres: [{relationship, name, of, of_name, label, routes:
/// [{path, label, links}]}]}`. Entries without a route are left out.
List<Where> parseWheres(Map<String, dynamic> j) => [
  for (final w in (j['wheres'] as List? ?? const []))
    if (w is Map)
      if ([
        for (final r in (w['routes'] as List? ?? const []))
          if (r is Map && r['path'] is String) WhereRoute(r['path'] as String, (r['label'] as String?) ?? '', (r['links'] as num?)?.toInt() ?? Paths.links(r['path'] as String)),
      ] case final routes when routes.isNotEmpty)
        Where(
          (w['relationship'] as String?) ?? Paths.relationship(routes.first.path),
          (w['name'] as String?) ?? '',
          (w['of'] as num?)?.toInt() ?? -1,
          (w['of_name'] as String?) ?? '',
          (w['label'] as String?) ?? '',
          routes..sort((a, b) => a.links.compareTo(b.links)),
        ),
];

/// Where the answers come from and go to; set by the app (see [Wheres.configure]) and by tests.
class Wheres {
  Wheres._();

  static String? Function(String key)? _read;
  static void Function(String key, String value)? _write;
  static Future<Map<String, dynamic>> Function(String table)? _fetch;
  static bool _demo = false;
  static final _mem = <String, List<Where>>{};
  static final _fresh = <String>{};

  /// How long a stored answer is used before asking again (when online).
  static const keep = Duration(days: 1);

  static void configure({
    required String? Function(String key) read,
    required void Function(String key, String value) write,
    required Future<Map<String, dynamic>> Function(String table) fetch,
    bool demo = false,
  }) {
    _read = read;
    _write = write;
    _fetch = fetch;
    _demo = demo;
    _mem.clear();
    _fresh.clear();
  }

  /// Already on the device (memory, the stored answer or the demo fixture), without asking.
  static List<Where>? stored(String table) {
    if (_mem[table] case final m?) return m;
    if (_demo) {
      final raw = demoWheres[table];
      return raw == null ? null : _mem[table] = parseWheres(jsonDecode(raw) as Map<String, dynamic>);
    }
    final raw = _read?.call('wheres:$table');
    if (raw == null) return null;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final list = parseWheres((j['answer'] as Map).cast<String, dynamic>());
      final at = (j['at'] as num?)?.toInt() ?? 0;
      if (DateTime.now().millisecondsSinceEpoch - at < keep.inMilliseconds) _fresh.add(table);
      return _mem[table] = list;
    } catch (_) {
      return null;
    }
  }

  /// The choices for `table`: the stored answer, refreshed when `online` and it is a day old or
  /// was never fetched. Null when there is nothing on the device and it cannot be fetched.
  static Future<List<Where>?> load(String table, {required bool online}) async {
    final have = stored(table);
    if (_demo || !online || _fetch == null || (have != null && _fresh.contains(table))) return have;
    try {
      final j = await _fetch!(table);
      final list = parseWheres(j);
      _write?.call('wheres:$table', jsonEncode({'at': DateTime.now().millisecondsSinceEpoch, 'answer': j}));
      _fresh.add(table);
      return _mem[table] = list;
    } catch (_) {
      return have;
    }
  }
}
