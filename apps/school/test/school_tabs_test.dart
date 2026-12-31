// Administration and People: their tabs per role, empty and full, big text, a 320 wide phone and a wide screen; the Boarding
// switch and the other switches; the way back with the system Back button.
import 'package:eduxal_core/eduxal_core.dart' show ExSwitch;
import 'dart:convert';
import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart' show TokenStore, toastHost;
import 'package:eduxal_school/screens/roles_tab.dart' show RolesPlace;
import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/data/user_store.dart';
import 'package:eduxal_school/proto/sync.pb.dart' as pb;
import 'package:eduxal_school/screens/academics.dart' show hasAcademics, onlyPublishedTimetables, termSectionsFor;
import 'package:eduxal_school/screens/admin_tab.dart';
import 'package:eduxal_school/screens/people_tabs.dart';
import 'package:eduxal_school/screens/places.dart';
import 'package:eduxal_school/screens/records_data.dart';
import 'package:eduxal_school/screens/records_settings.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/ui/kit.dart' show schoolTheme, forgetOpenDialogs;
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/ui/shell.dart' show destsFor, moreDestsFor, sectionsFor, tabbedDests;
import 'package:eduxal_school/ui/switch_row.dart';
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/harness.dart' show insertRow;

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

/// Administration's tabs, and People's, for each.
const expectedAdmin = <String, List<String>>{
  'owner': ['settings', 'health', 'discipline', 'history'],
  'head': ['settings', 'history'],
  'teacher': [],
  'class teacher': [],
  'librarian': [],
  'cook': [],
  'matron': [],
  'lab person': [],
  'guardian': [],
};

const expectedPeople = <String, List<String>>{
  'owner': ['students', 'staff', 'guardians', 'departments', 'roles'],
  'head': ['students', 'staff', 'departments', 'roles'],
  'teacher': [],
  'class teacher': ['students'],
  'librarian': [],
  'cook': [],
  'matron': [],
  'lab person': [],
  'guardian': [],
};

Future<SchoolCtx> school(String role, {bool online = false}) async {
  SharedPreferences.setMockInitialValues({});
  final sync = SchoolSync.memory(sid, tokens, UserStore(Db.memory()));
  sync.onlineNow.value = online;
  return SchoolCtx(id: sid, name: 'Test', sync: sync, access: accessFor(sync.db, role), currency: 'KES', openSection: (_) {});
}

/// What this role may do, worked out from the school's rows (published timetables count).
Access accessFor(Db db, String role) {
  int r(String t) => cat.table(t)!.id;
  int a(String t, String x) => cat.table(t)!.action(x)!.id;
  return Access.compute(db, me, cat, {
    'owner': role == 'owner',
    'can': [for (final (t, x) in roles[role] ?? const <(String, String)>[]) Grant(r(t), a(t, x), Scope.school, null, null, null).toJson()],
  });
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
    for (final role in expectedAdmin.keys) {
      test('$role: Administration ${expectedAdmin[role]!.isEmpty ? 'none' : expectedAdmin[role]!.join(', ')}; People ${expectedPeople[role]!.isEmpty ? 'none' : expectedPeople[role]!.join(', ')}', () async {
        final s = await school(role);
        expect(adminTabKeys(s.access), expectedAdmin[role]);
        expect(peopleTabKeys(s.access), expectedPeople[role]);
        expect(adminTabKeys(s.access).length, lessThanOrEqualTo(5));
        expect(peopleTabKeys(s.access).length, lessThanOrEqualTo(5));
        // Administration shows only when it has a tab
        expect(destsFor(s.access).any((d) => d.key == 'admin'), expectedAdmin[role]!.isNotEmpty);
        expect(destsFor(s.access).any((d) => d.key == 'people'), expectedPeople[role]!.isNotEmpty);
      });
    }
    test('a timetable that is published adds Timetable to Academics for anyone, and Academics opens on it for those with nothing else', () async {
      final s = await school('guardian');
      expect(hasAcademics(s.access), isFalse);
      final now = DateTime.now().millisecondsSinceEpoch;
      insertRow(s.db, 'timetables', {'id': bytesOf(hx(40)), 'name': 'Term 1', 'status': 1, 'created': now, 'updated': now});
      insertRow(s.db, 'slots', {'id': bytesOf(hx(41)), 'timetable': bytesOf(hx(40)), 'allocation': bytesOf(hx(42))});
      expect(accessFor(s.db, 'guardian').published, isFalse, reason: 'a timetable with no lessons here would open empty');
      insertRow(s.db, 'allocations', {'id': bytesOf(hx(42)), 'stream': bytesOf(hx(44)), 'subject': bytesOf(hx(45)), 'teacher': bytesOf(hx(46)), 'weekly': 1});
      final a = accessFor(s.db, 'guardian');
      expect(a.published, isTrue);
      expect([for (final x in termSectionsFor(a)) x.key], ['timetable']);
      expect(hasAcademics(a), isTrue);
      expect(onlyPublishedTimetables(a), isTrue);
      expect(destsFor(a).map((d) => d.key), containsAll(['academics', 'notices']));
    });
    test('People and Administration have a bar of their own; More lists what the bar does not, and only the main places', () async {
      final s = await school('owner');
      final more = {for (final d in moreDestsFor(s.access)) d.key};
      final all = {for (final d in destsFor(s.access)) d.key};
      final bar = {for (final x in sectionsFor(s.access)) x.key};
      expect(tabbedDests, {'people', 'admin'});
      for (final k in ['people', 'academics', 'notices', 'admin']) {
        expect(all, contains(k), reason: '$k is a main place');
        expect(bar.contains(k) || more.contains(k), isTrue, reason: '$k is in the bar or in More');
      }
      for (final old in ['students', 'roles', 'terms', 'history', 'school', 'pay', 'requests', 'health', 'discipline']) {
        expect(all, isNot(contains(old)), reason: '$old is no entry of its own now');
      }
    });
  });

  group('the page', () {
    const sizes = {'phone': Size(390, 844), 'narrow 320': Size(320, 640), 'wide': Size(1280, 800)};
    for (final role in expectedAdmin.keys) {
      for (final sz in sizes.entries) {
        for (final text in [1.0, 2.0]) {
          for (final full in [false, true]) {
            testWidgets('$role · ${sz.key} · text $text · ${full ? 'full' : 'empty'}', (t) async {
              final s = await school(role);
              if (full) fill(s);
              for (final tab in adminTabKeys(s.access)) {
                await pump(t, s, AdminPlace(at: PlaceAt(tab: tab)), size: sz.value, text: text);
                expect(t.takeException(), isNull, reason: 'Administration $tab');
              }
              for (final tab in peopleTabKeys(s.access)) {
                await pump(t, s, PeoplePlace(at: PlaceAt(tab: tab)), size: sz.value, text: text);
                expect(t.takeException(), isNull, reason: 'People $tab');
              }
            });
          }
        }
      }
    }
  });

  group('moving about', () {
    testWidgets('every Administration tab opens, the chosen tab is remembered, the system Back button leaves', (t) async {
      final s = await school('owner');
      fill(s);
      await pump(t, s, Builder(builder: (c) => ElevatedButton(onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => School(ctx: s, child: Scaffold(body: AdminPlace(at: PlaceAt(tab: 'settings')))))), child: const Text('open'))));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      for (final name in ['Health', 'Discipline', 'History']) {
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

    testWidgets('People opens its lists and a link for another tab switches the open page', (t) async {
      final s = await school('head');
      fill(s);
      await pump(t, s, PeoplePlace(at: PlaceAt(tab: 'students')));
      expect(find.text('Student 1'), findsWidgets);
      late StateSetter set;
      var at = PlaceAt(tab: 'staff');
      await pump(t, s, StatefulBuilder(builder: (c, x) {
        set = x;
        return PeoplePlace(at: at);
      }));
      expect(find.text('Subordinate'), findsOneWidget);
      set(() => at = PlaceAt(tab: 'staff', sub: 'teachers'));
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('No teachers yet'), findsOneWidget);
      set(() => at = PlaceAt(tab: 'students'));
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('Student 1'), findsWidgets);
      set(() => at = PlaceAt(tab: 'roles'));
      await t.pump(const Duration(milliseconds: 400));
      expect(find.byType(RolesPlace), findsOneWidget, reason: 'the Roles tab is the list of roles');
      expect(find.text('Permissions'), findsNothing, reason: 'its tabs are on a role\'s own page');
    });
  });

  group('the Boarding switch', () {
    Future<SchoolCtx> open(WidgetTester t, {String role = 'owner'}) async {
      final s = await school(role);
      await pump(t, s, Builder(builder: (c) => SingleChildScrollView(child: BoardingSwitch(top: 0))));
      return s;
    }

    ExSwitch sw(WidgetTester t) => t.widget<ExSwitch>(find.byType(ExSwitch));

    testWidgets('on: shows at once, no question, works offline and queues', (t) async {
      final s = await open(t);
      expect(sw(t).value, isFalse);
      await t.tap(find.byType(ExSwitch));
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
      await t.tap(find.byType(ExSwitch));
      await t.pump();
      await t.pump(const Duration(seconds: 5));
      await t.tap(find.byType(ExSwitch));
      await t.pumpAndSettle();
      expect(find.text('Switch boarding off?'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(sw(t).value, isTrue);
      expect(boardingOn(s.db), isTrue);
      await t.tap(find.byType(ExSwitch));
      await t.pumpAndSettle();
      await t.tap(find.text('Switch off'));
      await t.pumpAndSettle();
      expect(sw(t).value, isFalse);
      expect(boardingOn(s.db), isFalse);
      await t.pump(const Duration(seconds: 5));
    });

    testWidgets('refused by the school: it goes back by itself and a plain message says so', (t) async {
      final s = await open(t);
      await t.tap(find.byType(ExSwitch));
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
      expect(find.byType(ExSwitch), findsNothing);
    });
  });
}
