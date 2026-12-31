// What the books last said is kept on the device: a page opens on it at once, is read again, and still shows with no connection.
import 'package:eduxal_core/eduxal_core.dart' show ExSpinner;
import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart' show ApiError;
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/screens/fin_accounts.dart';
import 'package:eduxal_school/screens/fin_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/harness.dart';

void main() {
  tearDown(() {
    Books.fake = null;
    Books.forgetAhead();
  });

  Widget page({bool live = false}) => BooksView(what: 'trial', query: const {'on': 1}, live: live, builder: (c, d) => Text('Total ${d['total']}'));

  testWidgets('a page opens on what was read last, then shows what is read now', (t) async {
    final s = await memorySchool(test: false);
    Books.fake = (school, what, q) async => {'total': 100};
    await pumpPage(t, s, page());
    expect(find.text('Total 100'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    // the server takes its time: the last figures are there meanwhile, and no circle
    final slow = Completer<Map<String, Object?>>();
    Books.fake = (school, what, q) => slow.future;
    await pumpPage(t, s, page());
    expect(find.text('Total 100'), findsOneWidget);
    expect(find.byType(ExSpinner), findsNothing);
    slow.complete({'total': 250});
    await t.pumpAndSettle();
    expect(find.text('Total 250'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('with no connection it shows what was read last and says when', (t) async {
    final s = await memorySchool(test: false);
    Books.fake = (school, what, q) async => {'total': 100};
    await pumpPage(t, s, page());
    await t.pumpWidget(const SizedBox());
    Books.fake = (school, what, q) async => throw ApiError(0, 'offline', 'No connection.');
    await pumpPage(t, s, page());
    expect(find.text('Total 100'), findsOneWidget);
    expect(find.textContaining('As read'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    // a page people work on does the same when it cannot be read
    await pumpPage(t, s, page(live: true));
    expect(find.text('Total 100'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('never read and no connection: it says so and can be tried again', (t) async {
    final s = await memorySchool(test: false);
    Books.fake = (school, what, q) async => throw ApiError(0, 'offline', 'No connection.');
    await pumpPage(t, s, page());
    expect(find.text('Try again'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('someone who may no longer read it does not see what was kept', (t) async {
    final s = await memorySchool(test: false);
    Books.fake = (school, what, q) async => {'total': 100};
    await pumpPage(t, s, page());
    await t.pumpWidget(const SizedBox());
    Books.fake = (school, what, q) async => throw ApiError(403, 'forbidden', 'You may not read this.');
    await pumpPage(t, s, page());
    expect(find.text('Total 100'), findsNothing);
    expect(Books.kept(s.db, 'trial', const {'on': 1}), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('the journals open on the first page read last', (t) async {
    final s = await memorySchool(test: false);
    Map<String, Object?> one(String memo) => {'journals': [{'id': 'aa', 'number': 7, 'status': 1, 'memo': memo, 'day': 0, 'kind': 0, 'total': 500}], 'next': null};
    Books.fake = (school, what, q) async => one('Chalk');
    await pumpPage(t, s, const SingleChildScrollView(child: JournalsTab()));
    expect(find.textContaining('Chalk'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    Books.fake = (school, what, q) async => throw ApiError(0, 'offline', 'No connection.');
    await pumpPage(t, s, const SingleChildScrollView(child: JournalsTab()));
    expect(find.textContaining('Chalk'), findsOneWidget);
    expect(find.textContaining('As read'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  test('a reset from the school removes what was kept, and only so many answers are kept', () async {
    final s = await memorySchool(test: false);
    Books.fake = (school, what, q) async => {'n': q['i']};
    for (var i = 0; i < Books.most + 5; i++) {
      await Books.get(s.id, 'trial', {'i': i}, s.db);
    }
    expect(s.db.count('SELECT count(*) FROM books_kept'), Books.most);
    Schema.current!.wipe(s.db);
    expect(s.db.count('SELECT count(*) FROM books_kept'), 0);
  });

  test('the main pages are read ahead once', () async {
    final s = await memorySchool(test: false, online: true);
    final asked = <String>[];
    Books.fake = (school, what, q) async {
      asked.add(what);
      return <String, Object?>{'ok': 1};
    };
    await Books.readAhead(s, [('trial', const {}), ('dashboard', const {})]);
    await Books.readAhead(s, [('trial', const {}), ('dashboard', const {})]);
    expect(asked, ['trial', 'dashboard']);
    expect(Books.kept(s.db, 'dashboard'), isNotNull);
  });
}
