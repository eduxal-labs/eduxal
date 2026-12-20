import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/data/wheres.dart';
import 'package:eduxal_school/data/wheres_demo.dart';

void main() {
  final cat = Catalogue.parse(jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>);

  test('reads the wheres answer, shortest routes first', () {
    final list = parseWheres({
      'wheres': [
        {
          'relationship': 'allocations.teacher.stream',
          'name': 'teacher',
          'of': 23,
          'of_name': 'streams',
          'label': 'I am teacher of a stream',
          'routes': [
            {'path': 'student>students/<placements.student/stream>streams@allocations.teacher.stream', 'label': 'x', 'links': 3},
            {'path': 'stream>streams@allocations.teacher.stream', 'label': 'y', 'links': 1},
          ],
        },
        {'relationship': 'nothing', 'routes': <Object>[]},
      ],
    });
    expect(list, hasLength(1));
    expect(list.first.ofName, 'streams');
    expect(list.first.routes.map((r) => r.links), [1, 3]);
    for (final raw in demoWheres.values) {
      expect(parseWheres(jsonDecode(raw) as Map<String, dynamic>), isNotEmpty);
    }
  });

  test('paths split into route and relationship', () {
    const p = 'student>students/<placements.student/stream>streams@allocations.teacher.stream';
    expect(Paths.relationship(p), 'allocations.teacher.stream');
    expect(Paths.route(p), 'student>students/<placements.student/stream>streams');
    expect(Paths.links(p), 3);
    expect(Paths.links('@guardians.user.student'), 0);
  });

  test('conditions read in plain words', () {
    expect(cat.relationships['guardians.user.student']?.ofName, 'students');
    expect(cat.pathWords('student>students@guardians.user.student'), 'only where they are guardian of the student');
    expect(cat.pathWords('@guardians.user.student+fees'), 'only where they are fees guardian of the student');
    expect(cat.pathWords('@incidents.staff.id'), 'only where they are author of the incident');
    expect(
      cat.pathWords('student>students/<placements.student/stream>streams@allocations.teacher.stream'),
      'only where they are teacher of the class (through its student, then its class placements, then its class)',
    );
    expect(cat.limitWords(null, 4, path: '@guardians.user.student'), startsWith('only where they are guardian of the student · only'));
    expect(cat.limitWords(1, null), cat.conditions[1]!.label);
    expect(cat.limitWords(null, null), isNull);
    expect(articleFor('incident'), 'an');
    expect(articleFor('student'), 'a');
  });

  test('wheres are kept on the device and used offline', () async {
    final kv = <String, String>{};
    var calls = 0;
    var fail = false;
    Wheres.configure(
      read: (k) => kv[k],
      write: (k, v) => kv[k] = v,
      fetch: (t) async {
        calls++;
        if (fail) throw Exception('offline');
        return jsonDecode(demoWheres[t]!) as Map<String, dynamic>;
      },
    );
    expect(await Wheres.load('students', online: false), isNull);
    final got = await Wheres.load('students', online: true);
    expect(got, isNotEmpty);
    expect(kv.containsKey('wheres:students'), isTrue);

    // A new run (memory empty) reads what was kept, without asking while it is fresh.
    Wheres.configure(read: (k) => kv[k], write: (k, v) => kv[k] = v, fetch: (t) async => throw Exception('no'));
    expect((await Wheres.load('students', online: false))?.length, got!.length);
    expect((await Wheres.load('students', online: true))?.length, got.length);

    // A day old: asked again; when that fails, what is kept is used.
    final old = jsonDecode(kv['wheres:students']!) as Map<String, dynamic>;
    kv['wheres:students'] = jsonEncode({...old, 'at': 0});
    fail = true;
    Wheres.configure(read: (k) => kv[k], write: (k, v) => kv[k] = v, fetch: (t) async {
      calls++;
      throw Exception('offline');
    });
    expect((await Wheres.load('students', online: true))?.length, got.length);
    expect(calls, 2);
  });

  test('open conditions are judged on the device by their relationship', () {
    final raw = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
    final db = Db.memory();
    Schema.from(raw).apply(db);
    final me = 'ab' * 12;
    final kid = 'cd' * 12;
    final other = 'ef' * 12;
    final now = DateTime.now().millisecondsSinceEpoch;
    db.execute('INSERT INTO guardians (student, user, kind, "primary", fees, pickup, created, updated) VALUES (?, ?, 0, 0, 1, 0, ?, ?)', [bytesOf(kid), bytesOf(me), now, now]);
    final incidents = cat.table('incidents')!;
    final list = incidents.action('list')!;
    final view = incidents.action('view')!;
    Grant g(int action, String path) => Grant(incidents.id, action, Scope.school, null, null, null, path: path);
    final a = Access.compute(db, me, cat, {
      'can': [g(list.id, 'student>students@guardians.user.student+fees').toJson(), g(view.id, 'student>students@guardians.user.student+primary').toJson()],
    });
    expect(a.grants.first.path, 'student>students@guardians.user.student+fees');
    expect(a.anywhere('incidents', 'list'), isTrue);
    expect(a.can('incidents', 'list', [(scope: Scope.student, object: kid)]), isTrue);
    expect(a.can('incidents', 'list', [(scope: Scope.student, object: other)]), isFalse);
    // Not a primary guardian anywhere: the line applies nowhere.
    expect(a.anywhere('incidents', 'view'), isFalse);
    // A path line never makes an Office section.
    expect(a.officeAreas.where((x) => x.key == 'discipline'), isEmpty);
    // Author of a row cannot be judged here: it may apply.
    final b = Access.compute(db, me, cat, {'can': [g(list.id, '@incidents.staff.id').toJson()]});
    expect(b.anywhere('incidents', 'list'), isTrue);
    expect(b.holdsFully(incidents.id, list.id, path: '@incidents.staff.id'), isTrue);
    expect(b.holdsFully(incidents.id, list.id), isFalse);
  });
}
