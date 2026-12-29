import 'dart:convert';
import 'dart:io';

import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/testing/accuracy.dart';
import 'package:eduxal_school/testing/test_school.dart';
import 'package:eduxal_school/ui/shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final raw = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
  final cat = Catalogue.parse(raw);
  Access access({required bool owner, required bool online, required bool offline, bool test = false}) {
    final db = Db.memory();
    Schema.from(raw).apply(db);
    return Access.compute(db, 'ab' * 12, cat, {'owner': owner, 'can': const []}, online, offline, test);
  }

  test('there is no Test tools page in the menu, in any kind of school (Generate is on each page)', () {
    bool has(Access a) => destsFor(a).any((d) => d.key == 'test') || moreDestsFor(a).any((d) => d.key == 'test');
    for (final owner in [true, false]) {
      for (final test in [true, false]) {
        expect(has(access(owner: owner, online: false, offline: true, test: test)), isFalse);
        expect(has(access(owner: owner, online: true, offline: false, test: test)), isFalse);
      }
    }
    expect(destLabel('test'), 'test');
  });

  test('a Test school shows exactly the screens of its type', () {
    Set<String> keys(Access a) => {for (final d in [...destsFor(a), ...moreDestsFor(a)]) d.key};
    expect(keys(access(owner: true, online: false, offline: true, test: true)), keys(access(owner: true, online: false, offline: true)));
    expect(keys(access(owner: true, online: true, offline: false, test: true)), keys(access(owner: true, online: true, offline: false)));
  });

  Future<Json> call(String method, String path, [Json? body]) async {
    switch (path) {
      case 'sets':
        return {'items': [{'id': 'aa' * 12, 'title': 'Half'}]};
      case 'limit':
        return {'left': 8, 'limit': 10, 'used': 2};
      default:
        if (path.endsWith('/accuracy')) return {'totals': {'n': 0}, 'questions': []};
        if (path.startsWith('sets/')) return {'item': 'bb' * 12, 'students': [{'student': '01' * 12, 'name': 'Amina'}, {'student': '02' * 12, 'name': 'Brian'}]};
        return {'run': null, 'rows': 0};
    }
  }

  testWidgets('Fill in papers: one student, then everyone, with progress', (tester) async {
    final written = <String>[];
    final ai = <bool>[];
    await tester.pumpWidget(MaterialApp(
      home: FillPapersPage(call: call, set: 'aa' * 12, school: null, writer: (s, useAi) async {
        written.add(s);
        ai.add(useAi);
      }),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Everyone (2)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('oneStudent')));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(find.byKey(const Key('write'))).onPressed, isNull, reason: 'pick a student first');
    await tester.tap(find.byKey(const Key('pickStudent')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Brian').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('write')));
    await tester.pumpAndSettle();
    expect(written, ['02' * 12]);
    expect(find.text('1 paper handed in'), findsOneWidget);
    expect(ai, [false], reason: 'AI wording is off by default');
    await tester.tap(find.byKey(const Key('everyone')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('aiWords')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('write')));
    await tester.pumpAndSettle();
    expect(written.length, 3);
    expect(ai.last, isTrue);
    expect(find.text('2 papers handed in'), findsOneWidget);
    expect(fillWords(1, 2), '1 of 2 papers handed in');
  });
}
