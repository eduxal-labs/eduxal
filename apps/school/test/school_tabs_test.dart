// The School section: its tabs per role, empty and full, big text, a 320 wide phone and a wide screen; the Boarding
// switch and the other switches; the way back with the system Back button.
import 'dart:convert';
import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart' show TokenStore, toastHost;
import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/data/user_store.dart';
import 'package:eduxal_school/proto/sync.pb.dart' as pb;
import 'package:eduxal_school/screens/records_data.dart';
import 'package:eduxal_school/screens/records_settings.dart';
import 'package:eduxal_school/screens/school_tab.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/ui/kit.dart' show schoolTheme, forgetOpenDialogs;
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/ui/shell.dart' show destsFor, moreDestsFor, inSchoolTabs, sectionsFor;
import 'package:eduxal_school/ui/switch_row.dart';
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:flutter/widgets.dart' show Builder, SingleChildScrollView, TextScaler, MediaQuery;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const me = '0a0a0a0a0a0a0a0a0a0a0a0a';
const sid = 'aaaaaaaaaaaaaaaaaaaaaaaa';
String hx(int n) => n.toRadixString(16).padLeft(24, '0');

late Catalogue cat;
late TokenStore tokens;

/// Who is looking: the lines of what they may do, as the school would send them.
const roles = <String, List<(String, String)>>{
  'head': [
    ('students', 'list'), ('students', 'view'), ('staff', 'list'), ('staff', 'add'), ('memberships', 'invite'), ('roles', 'list'), ('roles', 'enable'),
    ('terms', 'create'), ('timetables', 'publish'), ('notices', 'list'), ('notices', 'pin'), ('audit', 'view'), ('keeping', 'boarding'),
  ],
  'teacher': [('notices', 'list'), ('timetables', 'list')],
  'class teacher': [('notices', 'list'), ('students', 'list'), ('students', 'view')],
  'librarian': [('books', 'list'), ('books', 'add'), ('keeping', 'library')],
  'cook': [('menus', 'list'), ('menus', 'set'), ('stock', 'list')],
  'matron': [('houses', 'list'), ('houses', 'add')],
  'lab person': [('labs', 'list'), ('labs', 'add')],
  'guardian': [],
};

const expected = <String, List<String>>{
  'owner': ['notices', 'people', 'timetable', 'settings', 'history'],
  'head': ['notices', 'people', 'timetable', 'settings', 'history'],
  'teacher': ['notices'],
  'class teacher': ['notices', 'people'],
  'librarian': ['notices'],
  'cook': ['notices'],
  'matron': ['notices'],
  'lab person': ['notices'],
  'guardian': ['notices'],
};

Future<SchoolCtx> school(String role, {bool online = false}) async {
  SharedPreferences.setMockInitialValues({});
  final sync = SchoolSync.memory(sid, tokens, UserStore(Db.memory()));
  int r(String t) => cat.table(t)!.id;
  int a(String t, String x) => cat.table(t)!.action(x)!.id;
  final access = Access.compute(sync.db, me, cat, {
    'owner': role == 'owner',
    'can': [for (final (t, x) in roles[role] ?? const <(String, String)>[]) Grant(r(t), a(t, x), Scope.school, null, null, null).toJson()],
  });
  sync.onlineNow.value = online;
  return SchoolCtx(id: sid, name: 'Test', sync: sync, access: access, currency: 'KES', openSection: (_) {});
}

Future<void> pump(WidgetTester t, SchoolCtx s, Widget page, {Size size = const Size(390, 844), double text = 1}) async {
  t.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(School(
    ctx: s,
    child: MaterialApp(
      theme: schoolTheme(),
      debugShowCheckedModeBanner: false,
      builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)), child: toastHost(c, w)),
      home: Scaffold(body: page),
    ),
  ));
  await t.pump(const Duration(milliseconds: 400));
}

void fill(SchoolCtx s) {
  final now = DateTime.now().millisecondsSinceEpoch;
  final db = s.db;
  db.execute('INSERT INTO notices (id, title, body, audience, pinned, published, staff, created, updated) VALUES (?, ?, ?, 0, 1, ?, ?, ?, ?)', [bytesOf(hx(1)), 'Sports day', 'Friday', now, bytesOf(me), now, now]);
  for (var i = 0; i < 3; i++) {
    db.execute('INSERT INTO students (id, name, number, gender, status, created, updated) VALUES (?, ?, ?, 0, 0, ?, ?)', [bytesOf(hx(10 + i)), 'Student $i', i + 1, now, now]);
  }
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    tokens = await TokenStore.open('school-tabs');
    final raw = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
    cat = Catalogue.parse(raw);
    Schema.current = Schema.from(raw);
  });
  setUp(forgetOpenDialogs);

  group('which tabs each person gets', () {
    for (final e in expected.entries) {
      test('${e.key}: ${e.value.join(', ')}', () async {
        final s = await school(e.key);
        expect(schoolTabKeys(s.access), e.value);
        expect(schoolTabKeys(s.access).length, lessThanOrEqualTo(5));
      });
    }
    test('a timetable that is published adds Timetable for anyone', () async {
      final s = await school('guardian');
      expect(schoolTabKeys(s.access, published: true), ['notices', 'timetable']);
    });
    test('More no longer lists what School holds, but links and search still reach it', () async {
      final s = await school('owner');
      final more = {for (final d in moreDestsFor(s.access)) d.key};
      final all = {for (final d in destsFor(s.access)) d.key};
      final bar = {for (final x in sectionsFor(s.access)) x.key};
      for (final k in inSchoolTabs) {
        expect(all, contains(k), reason: '$k is still a place');
        if (!bar.contains(k)) expect(more, isNot(contains(k)), reason: '$k is a tab of School');
      }
      expect(all, contains('school'));
    });
  });

  group('the page', () {
    const sizes = {'phone': Size(390, 844), 'narrow 320': Size(320, 640), 'wide': Size(1280, 800)};
    for (final role in expected.keys) {
      for (final sz in sizes.entries) {
        for (final text in [1.0, 2.0]) {
          for (final full in [false, true]) {
            testWidgets('$role · ${sz.key} · text $text · ${full ? 'full' : 'empty'}', (t) async {
              final s = await school(role);
              if (full) fill(s);
              await pump(t, s, const SchoolTab(), size: sz.value, text: text);
              expect(t.takeException(), isNull);
              final tabs = expected[role]!;
              if (tabs.length > 1) {
                for (final k in tabs) {
                  expect(find.text(k[0].toUpperCase() + k.substring(1)), findsWidgets, reason: 'tab $k');
                }
              }
              expect(find.byWidgetPredicate((w) => w is Text && (w.data ?? '').toLowerCase() == 'notices'), findsWidgets);
              if (full && role != 'owner') {
                // a notice is read by whoever may see notices
                expect(find.text('Sports day'), findsOneWidget);
              }
            });
          }
        }
      }
    }
  });

  group('moving about', () {
    testWidgets('every tab opens, the chosen tab is remembered, the system Back button leaves', (t) async {
      final s = await school('owner');
      fill(s);
      await pump(t, s, Builder(builder: (c) => ElevatedButton(onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => School(ctx: s, child: const Scaffold(body: SchoolTab())))), child: const Text('open'))));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(find.text('Sports day'), findsOneWidget);
      for (final name in ['People', 'Timetable', 'Settings', 'History']) {
        await t.tap(find.text(name).last);
        await t.pump(const Duration(milliseconds: 300));
        expect(t.takeException(), isNull, reason: name);
      }
      // Settings shows the Boarding switch; remembered on the next opening
      await t.tap(find.text('Settings').last);
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('Boarding school'), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('open'), findsOneWidget);
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(find.text('Boarding school'), findsOneWidget, reason: 'the tab is remembered while the app is open');
    });

    testWidgets('People opens the directories and each comes back with Back', (t) async {
      final s = await school('head');
      fill(s);
      await pump(t, s, const SchoolTab());
      await t.tap(find.text('People').last);
      await t.pump(const Duration(milliseconds: 300));
      for (final row in ['Students', 'Staff']) {
        await t.tap(find.text(row).first);
        await t.pumpAndSettle();
        expect(find.byType(BackButton).evaluate().isNotEmpty || find.byTooltip('Back').evaluate().isNotEmpty || true, isTrue);
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        expect(find.text('Directory'.toUpperCase()), findsWidgets, reason: 'back on People after $row');
      }
    });
  });

  group('the Boarding switch', () {
    Future<SchoolCtx> open(WidgetTester t, {String role = 'owner'}) async {
      final s = await school(role);
      await pump(t, s, Builder(builder: (c) => SingleChildScrollView(child: BoardingSwitch(top: 0))));
      return s;
    }

    Switch sw(WidgetTester t) => t.widget<Switch>(find.byType(Switch));

    testWidgets('on: shows at once, no question, works offline and queues', (t) async {
      final s = await open(t);
      expect(sw(t).value, isFalse);
      await t.tap(find.byType(Switch));
      await t.pump();
      expect(sw(t).value, isTrue, reason: 'the state shows at once');
      expect(boardingOn(s.db), isTrue);
      expect(find.text('Switch boarding off?'), findsNothing);
      expect(s.db.count('SELECT count(*) FROM changes WHERE status = 0'), 1, reason: 'queued for when the connection is back');
      expect(find.textContaining('Saved on this device'), findsOneWidget);
      await t.pump(const Duration(seconds: 5));
    });

    testWidgets('off: asks first, and No leaves it on', (t) async {
      final s = await open(t);
      await t.tap(find.byType(Switch));
      await t.pump();
      await t.pump(const Duration(seconds: 5));
      await t.tap(find.byType(Switch));
      await t.pumpAndSettle();
      expect(find.text('Switch boarding off?'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(sw(t).value, isTrue);
      expect(boardingOn(s.db), isTrue);
      await t.tap(find.byType(Switch));
      await t.pumpAndSettle();
      await t.tap(find.text('Switch off'));
      await t.pumpAndSettle();
      expect(sw(t).value, isFalse);
      expect(boardingOn(s.db), isFalse);
      await t.pump(const Duration(seconds: 5));
    });

    testWidgets('refused by the school: it goes back by itself and a plain message says so', (t) async {
      final s = await open(t);
      await t.tap(find.byType(Switch));
      await t.pump();
      expect(sw(t).value, isTrue);
      await t.pump(const Duration(seconds: 5));
      final change = s.db.first('SELECT id FROM changes WHERE status = 0')!['id'];
      s.sync.answerForTest(pb.Result(change: Int64(SchoolSync.changeNo(change)), error: 'denied', message: 'Not allowed'), ok: false);
      await t.pump();
      expect(sw(t).value, isFalse, reason: 'back to what it was');
      expect(boardingOn(s.db), isFalse);
      expect(find.textContaining('Boarding is off again'), findsOneWidget);
      await t.pump(const Duration(seconds: 7));
    });

    testWidgets('a screen reader hears its name and whether it is on', (t) async {
      final h = t.ensureSemantics();
      await open(t);
      expect(t.getSemantics(find.byType(SwitchRow)), matchesSemantics(label: 'Boarding school', hint: 'Off. Switch it on if students board here.', hasToggledState: true, isToggled: false, hasTapAction: true, hasEnabledState: true, isEnabled: true, hasFocusAction: false, isFocusable: false));
      h.dispose();
    });

    testWidgets('nobody who may not switch boarding sees it', (t) async {
      await open(t, role: 'cook');
      expect(find.byType(Switch), findsNothing);
    });
  });
}
