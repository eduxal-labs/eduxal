// What the academics tests share: a school with academic years, the grades with their curriculum bands, and a way to read what the device has queued to send.
import 'dart:convert';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' show toastHost;
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/ui/kit.dart' show schoolTheme;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, Scaffold;
import 'package:eduxal_school/ui/scope.dart';
import 'package:protobuf/protobuf.dart';

import '../support/harness.dart';

const oneDay = 86400000;

Uint8List aid(int n) => idOf(n);

/// One queued action: its name, what the person was told, and its arguments as the message it is.
class Queued {
  Queued(this.name, this.what, this.args);
  final String name;
  final String what;
  final Uint8List args;
  T msg<T extends GeneratedMessage>(T Function(List<int>) from) => from(args);
}

List<Queued> queuedAll(Db db) => [
  for (final r in db.select('SELECT "values" FROM changes ORDER BY created, rowid'))
    () {
      final v = jsonDecode(r['values'] as String) as Map;
      return Queued('${v['resource']}.${v['name']}', '${v['what']}', base64.decode(v['args'] as String));
    }(),
];

/// A school with a year that is on now (its Term I over, Term II now, Term III ahead), the year before it (three terms, all over), and an older year that was made by an app that knew no
/// years (its terms name a year number, no year holds them).
SchoolCtx yearsSchool(SchoolCtx s) {
  fillYears(s.db);
  return s;
}

/// The rows of [yearsSchool] in any school's database.
void fillYears(Db db) {
  final now = DateTime.now().millisecondsSinceEpoch;
  final y = DateTime.now().year;
  void year(int n, String name, int number, List<(int, int, int)> terms) {
    insertRow(db, 'years', {'id': aid(n), 'name': name, 'number': number, 'starts': terms.first.$2, 'ends': terms.last.$3, 'created': now, 'updated': now});
    for (final (i, t) in terms.indexed) {
      insertRow(db, 'terms', {'id': aid(n + 1 + i), 'year': number, 'number': t.$1, 'name': 'Term ${t.$1} $name', 'starts': t.$2, 'ends': t.$3, 'created': now, 'academic': aid(n)});
    }
  }

  year(100, '$y', y, [(1, now - 200 * oneDay, now - 120 * oneDay), (2, now - 30 * oneDay, now + 60 * oneDay), (3, now + 100 * oneDay, now + 160 * oneDay)]);
  year(110, '${y - 1}', y - 1, [(1, now - 560 * oneDay, now - 480 * oneDay), (2, now - 460 * oneDay, now - 380 * oneDay), (3, now - 360 * oneDay, now - 300 * oneDay)]);
  // terms that no year holds (nothing lost from the list)
  insertRow(db, 'terms', {'id': aid(120), 'year': y - 3, 'number': 1, 'name': 'Term 1 ${y - 3}', 'starts': now - 1200 * oneDay, 'ends': now - 1120 * oneDay, 'created': now});
  db.touch({'years', 'terms'});
}

/// Two grades of one curriculum, each with two subjects, and the curriculum's overall bands (A to D); a class with a student in each grade.
void gradesSchool(SchoolCtx s, {bool bands = true}) {
  final db = s.db;
  final now = DateTime.now().millisecondsSinceEpoch;
  insertRow(db, 'curriculums', {'id': aid(200), 'name': '8-4-4', 'ranking': 1});
  insertRow(db, 'grades', {'id': aid(201), 'curriculum': aid(200), 'name': 'Form 1', 'position': 1});
  insertRow(db, 'grades', {'id': aid(202), 'curriculum': aid(200), 'name': 'Form 2', 'position': 2});
  for (final (i, g) in [(0, 201), (1, 202)]) {
    insertRow(db, 'subjects', {'id': aid(210 + i * 2), 'grade': aid(g), 'name': 'Mathematics', 'position': 0});
    insertRow(db, 'subjects', {'id': aid(211 + i * 2), 'grade': aid(g), 'name': 'English', 'position': 1});
  }
  if (bands) {
    for (final (i, b) in [('A', 8000, 10000, 4), ('B', 6000, 7999, 3), ('C', 4000, 5999, 2), ('D', 0, 3999, 1)].indexed) {
      insertRow(db, 'bands', {'id': aid(220 + i), 'curriculum': aid(200), 'label': b.$1, 'min': b.$2, 'max': b.$3, 'points': b.$4, 'position': i});
    }
  }
  db.touch({'curriculums', 'grades', 'subjects', 'bands'});
  now;
}

/// A page inside the school with the app's own theme (so that sizes of buttons are the real ones), at a size and text scale.
Future<void> pumpThemed(WidgetTester t, SchoolCtx s, Widget page, {Size size = const Size(390, 844), double text = 1, bool settle = false}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    School(
      ctx: s,
      child: MaterialApp(
        theme: schoolTheme(),
        debugShowCheckedModeBanner: false,
        builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)), child: toastHost(c, w)),
        home: Scaffold(body: page),
      ),
    ),
  );
  if (settle) {
    await t.pumpAndSettle();
  } else {
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 600));
  }
}
