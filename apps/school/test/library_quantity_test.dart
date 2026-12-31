// The library's quantities: a list that says Total, Available and Loaned, Edit quantity (more copies: one action, codes made by the school;
// fewer: only copies on the shelf, and it says when more are out), and a new book that asks how many copies there are.
import 'package:eduxal_core/eduxal_core.dart' show ExTextField;
import 'dart:convert';

import 'package:eduxal_school/proto/actions.pb.dart' show CopiesMake, CopiesWithdraw;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart' show idOf;
import 'support/shell_kit.dart';

const owner = Who('owner', owner: true, me: {'staff'}, dests: [], people: [], admin: [], finance: [], academics: []);

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 5; i++) {
    await t.pump(const Duration(milliseconds: 400));
  }
}

dynamic withBook(dynamic school, {int shelf = 2, int out = 1, int lost = 0}) {
  final db = school.db;
  final now = DateTime.now().millisecondsSinceEpoch;
  insertRow(db, 'books', {'id': idOf(900), 'title': 'Atlas', 'subject': 'Geography', 'created': now});
  var n = 0;
  void copy(int status) => insertRow(db, 'copies', {'id': idOf(910 + n), 'book': idOf(900), 'code': 'AT-${++n}', 'status': status, 'created': now, 'updated': now});
  for (var i = 0; i < shelf; i++) {
    copy(0);
  }
  for (var i = 0; i < out; i++) {
    copy(1);
  }
  for (var i = 0; i < lost; i++) {
    copy(2);
  }
  db.touch({'books', 'copies'});
  return school;
}

List<(String, Object)> pending(dynamic school) => [
  for (final r in school.db.select('SELECT "values" FROM changes WHERE status = 0'))
    (((jsonDecode(r['values'] as String)) as Map)['name'] as String, base64.decode(((jsonDecode(r['values'] as String)) as Map)['args'] as String)),
];

void main() {
  shellTest('the list says Total, Available and Loaned, and lost or damaged only when there are some', (t) async {
    final school = withBook(schoolOf(owner, full: true), shelf: 2, out: 1, lost: 1);
    await pumpShell(t, school.id, size: const Size(1280, 720));
    School.of(t.element(find.byType(Scaffold).first)).openSection('library');
    await settle(t);
    expect(find.textContaining('Total 4 · Available 2 · Loaned 1 · Lost or damaged 1'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  shellTest('Edit quantity: more copies is one action, and says what it will do', (t) async {
    final school = withBook(schoolOf(owner, full: true), shelf: 2, out: 1);
    await pumpShell(t, school.id, size: const Size(1280, 720));
    School.of(t.element(find.byType(Scaffold).first)).openSection('library');
    await settle(t);
    await t.tap(find.textContaining('Total 3'));
    await settle(t);
    await t.tap(find.byTooltip('Edit quantity'));
    await settle(t);
    expect(find.textContaining('Total 3 · On the shelf 2 · Out 1'), findsOneWidget);
    await t.enterText(find.widgetWithText(ExTextField, 'Total copies'), '8');
    await t.pumpAndSettle();
    expect(find.text('Adds 5 copies, each with its own code.'), findsOneWidget);
    await t.enterText(find.widgetWithText(ExTextField, 'Code starts with (optional)'), 'ATL-');
    await t.tap(find.text('Add copies'));
    await settle(t);
    final p = pending(school);
    expect(p.length, 1, reason: 'one action, not five');
    expect(p.single.$1, 'make');
    final m = CopiesMake.fromBuffer(p.single.$2 as List<int>);
    expect(m.count.toInt(), 5);
    expect(m.prefix, 'ATL-');
    expect(t.takeException(), isNull);
  });

  shellTest('Edit quantity: fewer copies withdraws only those on the shelf, and says when more are out', (t) async {
    final school = withBook(schoolOf(owner, full: true), shelf: 3, out: 2);
    await pumpShell(t, school.id, size: const Size(1280, 720));
    School.of(t.element(find.byType(Scaffold).first)).openSection('library');
    await settle(t);
    await t.tap(find.textContaining('Total 5'));
    await settle(t);
    await t.tap(find.byTooltip('Edit quantity'));
    await settle(t);
    await t.enterText(find.widgetWithText(ExTextField, 'Total copies'), '1');
    await t.pumpAndSettle();
    expect(find.textContaining('Only 3 copies are on the shelf: 3 will be withdrawn. 1 more is out, lost or damaged and stays.'), findsOneWidget);
    await t.tap(find.text('Withdraw copies'));
    await settle(t);
    final p = pending(school);
    expect(p.single.$1, 'withdraw');
    expect(CopiesWithdraw.fromBuffer(p.single.$2 as List<int>).count.toInt(), 3);
    expect(find.textContaining('1 more is out'), findsWidgets);
  });

  shellTest('with every copy out nothing can be withdrawn', (t) async {
    final school = withBook(schoolOf(owner, full: true), shelf: 0, out: 2);
    await pumpShell(t, school.id, size: const Size(1280, 720));
    School.of(t.element(find.byType(Scaffold).first)).openSection('library');
    await settle(t);
    await t.tap(find.textContaining('Total 2'));
    await settle(t);
    await t.tap(find.byTooltip('Edit quantity'));
    await settle(t);
    await t.enterText(find.widgetWithText(ExTextField, 'Total copies'), '1');
    await t.pumpAndSettle();
    final button = t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Withdraw copies'));
    expect(button.onPressed, isNull);
  });

  shellTest('a new book asks how many copies, and its subject is a select (the school\'s subjects, General)', (t) async {
    final school = schoolOf(owner, full: true);
    await pumpShell(t, school.id, size: const Size(1280, 720));
    School.of(t.element(find.byType(Scaffold).first)).openSection('library');
    await settle(t);
    await t.tap(find.byTooltip('Add a book'));
    await settle(t);
    expect(find.text('How many copies (up to 500)'), findsOneWidget);
    expect(find.text('Subject'), findsWidgets);
    await t.tap(find.text('Subject').last);
    await settle(t);
    expect(find.text('General'), findsOneWidget);
    expect(find.text('Mathematics'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
