// A stand-in for the school's make endpoints, following the contract (base path /schools/{id}/test/): GET make, POST
// make/{kind}/preview, POST make/{kind} (repeated until done, safe to repeat), GET made, POST made/{run}/undo, POST made/clear.
// Only what the tests need: a few kinds with every field type, needs between kinds, steps, undo in two steps, and 409 depends.
import 'dart:math' as math;

import 'package:eduxal_core/eduxal_core.dart' show ApiError;

typedef Json = Map<String, dynamic>;

class FakeMake {
  FakeMake({this.stepDelay = Duration.zero, this.kinds = const ['students', 'placements', 'grades', 'streams', 'structures', 'invoices', 'payments', 'attendance', 'guardians'], this.steps = 3, this.old = false});

  /// How long each call takes (so a test can look at the progress).
  final Duration stepDelay;

  /// The kinds this school lists. A kind not here is not offered.
  List<String> kinds;
  final int steps;

  /// An older school: 404 for everything under make.
  bool old;

  /// Every call, "METHOD path".
  final log = <String>[];
  final bodies = <Json>[];

  /// What exists now, by kind.
  final have = <String, int>{};
  final runs = <Json>[];

  /// Drop the answer of the next step call (it is made, but the app never hears).
  int dropAnswers = 0;

  /// Fail the next call with a refusal.
  ApiError? failNext;
  var _undone = <String, int>{};
  final progress = <String, int>{};

  static const labels = {
    'students': 'Students', 'placements': 'Placements', 'grades': 'Grades', 'streams': 'Streams', 'structures': 'Fee structures', 'invoices': 'Invoices',
    'payments': 'Payments', 'attendance': 'Attendance', 'guardians': 'Guardians',
  };

  List<Json> _fields(String kind) => switch (kind) {
    'students' => [
      {'key': 'count', 'label': 'How many', 'type': 'int', 'default': 30, 'min': 1, 'max': 2000},
      {'key': 'girls', 'label': 'Gender', 'type': 'split', 'default': 50, 'left': 'Boys', 'right': 'Girls', 'hint': 'Percent of girls'},
      {'key': 'islamic', 'label': 'Names', 'type': 'split', 'default': 0, 'left': 'General', 'right': 'Islamic'},
      {'key': 'newer', 'label': 'Something new', 'type': 'hologram', 'default': 7},
    ],
    'structures' => [
      {'key': 'fee', 'label': 'Fee per term', 'type': 'money', 'default': 1500000, 'min': 0},
      {'key': 'boarding', 'label': 'Boarding', 'type': 'toggle', 'default': false},
      {'key': 'due', 'label': 'Due on', 'type': 'date', 'default': 1767225600000},
    ],
    'invoices' => [
      {'key': 'structure', 'label': 'Structure', 'type': 'choice', 'default': 'a' * 24, 'choices': [{'id': 'a' * 24, 'name': 'Term 1 fees', 'group': 'Day'}, {'id': 'b' * 24, 'name': 'Term 1 boarding', 'group': 'Boarding'}]},
      {'key': 'paid', 'label': 'Already paid', 'type': 'percent', 'default': 40, 'min': 0, 'max': 100},
      {'key': 'grades', 'label': 'Grades', 'type': 'multi', 'default': ['g1'], 'choices': [{'id': 'g1', 'name': 'Grade 7'}, {'id': 'g2', 'name': 'Grade 8'}]},
    ],
    _ => [
      {'key': 'count', 'label': 'How many', 'type': 'int', 'default': 5, 'min': 1, 'max': 100},
    ],
  };

  List<Json> _needs(String kind) {
    if (kind == 'invoices' && (have['structures'] ?? 0) == 0) {
      return [{'code': 'structures', 'message': 'There are no fee structures yet. Make them first.', 'maker': 'structures'}];
    }
    if (kind == 'placements' && ((have['students'] ?? 0) == 0 || (have['streams'] ?? 0) == 0)) {
      return [
        if ((have['students'] ?? 0) == 0) {'code': 'students', 'message': 'There are no students to place.', 'maker': 'students'},
        if ((have['streams'] ?? 0) == 0) {'code': 'streams', 'message': 'There are no classes to place them in.', 'maker': 'streams'},
      ];
    }
    if (kind == 'payments' && (have['invoices'] ?? 0) == 0) return [{'code': 'invoices', 'message': 'Nothing is charged yet.', 'maker': 'invoices'}];
    return const [];
  }

  Json _maker(String kind) {
    final needs = _needs(kind);
    return {'kind': kind, 'label': labels[kind] ?? kind, 'ready': needs.isEmpty, 'needs': needs, 'fields': _fields(kind), 'count': have[kind] ?? 0};
  }

  int _count(String kind, Json? options) => ((options?['count'] as num?)?.toInt()) ?? (_fields(kind).firstWhere((f) => f['key'] == 'count', orElse: () => {'default': 10})['default'] as num).toInt();

  Json _preview(String kind, Json options) {
    final needs = _needs(kind);
    final n = _count(kind, options);
    if (kind == 'students') {
      final girls = ((options['girls'] as num?)?.toInt() ?? 50);
      final g = (n * girls / 100).round();
      return {'ready': needs.isEmpty, 'needs': needs, 'total': n, 'lines': [{'label': 'girls', 'count': g}, {'label': 'boys', 'count': n - g}], 'sample': ['Amina Wanjiru', 'Brian Otieno', 'Fatuma Hassan', 'Kevin Kiptoo', 'Grace Achieng', 'Ali Mohamed']};
    }
    return {'ready': needs.isEmpty, 'needs': needs, 'total': n, 'lines': const [], 'sample': const []};
  }

  Future<Json> call(String method, String path, [Json? body]) async {
    log.add('$method $path');
    if (stepDelay > Duration.zero && method == 'POST' && path.startsWith('make/') && !path.endsWith('preview')) await Future<void>.delayed(stepDelay);
    if (body != null) bodies.add(body);
    if (old) throw ApiError(404, 'not_found', 'Not found');
    if (failNext != null) {
      final e = failNext!;
      failNext = null;
      throw e;
    }
    final q = path.indexOf('?');
    final p = q < 0 ? path : path.substring(0, q);
    final parts = p.split('/');
    if (method == 'GET' && p == 'make') {
      return {'makers': [for (final k in kinds) _maker(k)]};
    }
    if (method == 'GET' && p == 'made') {
      return {'items': [for (final r in runs.reversed) if ((r['left'] as int) > 0) {...r, 'made': r['left']}], 'total': runs.fold<int>(0, (a, r) => a + (r['left'] as int))};
    }
    if (method == 'POST' && p == 'made/clear') {
      return _undo(runs.where((r) => (r['left'] as int) > 0).toList());
    }
    if (method == 'POST' && parts.length == 3 && parts[0] == 'made' && parts[2] == 'undo') {
      final r = runs.firstWhere((r) => r['run'] == parts[1]);
      if (r['kind'] == 'structures' && (have['invoices'] ?? 0) > 0) {
        throw ApiError(409, 'depends', 'Invoices were made from these fee structures. Take back the invoices first.');
      }
      return _undo([r]);
    }
    if (method == 'POST' && parts.length == 3 && parts[0] == 'make' && parts[2] == 'preview') {
      if (!kinds.contains(parts[1])) throw ApiError(404, 'not_found', 'No such maker');
      final needs = _needs(parts[1]);
      if (needs.isNotEmpty) throw ApiError(409, 'needs', 'Something is missing.', data: {'needs': needs});
      return _preview(parts[1], (body?['options'] as Json?) ?? {});
    }
    if (method == 'POST' && parts.length == 2 && parts[0] == 'make') {
      final kind = parts[1];
      final needs = _needs(kind);
      if (needs.isNotEmpty) throw ApiError(409, 'needs', 'Something is missing.', data: {'needs': needs});
      final id = body!['run'] as String;
      final total = _count(kind, body['options'] as Json?);
      var r = runs.where((x) => x['run'] == id).firstOrNull;
      if (r == null) {
        r = {'run': id, 'kind': kind, 'label': labels[kind] ?? kind, 'made': 0, 'left': 0, 'created': DateTime.now().millisecondsSinceEpoch, 'done': false};
        runs.add(r);
      }
      final step = math.min(steps, (progress[id] ?? 0) + 1);
      progress[id] = step;
      final made = (total * step / steps).round();
      final delta = made - (r['made'] as int);
      r['made'] = made;
      r['left'] = made;
      have[kind] = (have[kind] ?? 0) + delta;
      final done = step >= steps;
      r['done'] = done;
      final answer = {'run': id, 'kind': kind, 'label': labels[kind] ?? kind, 'step': step, 'total': steps, 'made': made, 'done': done};
      if (dropAnswers > 0) {
        dropAnswers--;
        throw StateError('answer lost');
      }
      return answer;
    }
    throw ApiError(404, 'not_found', 'Not found');
  }

  Json _undo(List<Json> some) {
    // two steps: half the rows, then the rest
    var left = 0;
    for (final r in some) {
      final cur = r['left'] as int;
      final take = (cur / 2).ceil();
      r['left'] = cur - take;
      have[r['kind'] as String] = (have[r['kind'] as String] ?? 0) - take;
      left += cur - take;
    }
    if (left == 0) runs.removeWhere((r) => (r['left'] as int) == 0);
    return {'left': left, 'done': left == 0};
  }
}
