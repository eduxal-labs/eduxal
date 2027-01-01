// The whole shell: every old and new link leads to its page, an open People or Administration switches tab when a link asks,
// every destination opens and leaves again with the system Back button, and every menu shows at each size without a fault.
import 'package:eduxal_school/screens/academics.dart';
import 'package:eduxal_school/screens/audit_page.dart';
import 'package:eduxal_school/screens/finance.dart';
import 'package:eduxal_school/settings/settings_parts.dart' show settingsPartsFor;
import 'package:eduxal_school/settings/settings_place.dart' show SettingsPlace;
import 'package:eduxal_school/screens/grades.dart' show GradesArea;
import 'package:eduxal_school/screens/admin_tab.dart';
import 'package:eduxal_school/screens/notices_tab.dart';
import 'package:eduxal_school/screens/office_exams.dart' show ExamsArea;
import 'package:eduxal_school/screens/office_discipline.dart' show DisciplineArea;
import 'package:eduxal_school/screens/office_health.dart' show HealthArea;
import 'package:eduxal_school/screens/office_students.dart' show StudentsArea;
import 'package:eduxal_school/screens/office_terms.dart' show TermsArea;
import 'package:eduxal_school/screens/people_tabs.dart';
import 'package:eduxal_school/screens/places.dart';
import 'package:eduxal_school/screens/roles_tab.dart';
import 'package:eduxal_school/screens/staff_pay.dart';
import 'package:eduxal_school/screens/today.dart' show TodayScreen;
import 'package:eduxal_school/data/access.dart' show Grant, Scope;
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/ui/shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/shell_kit.dart';

/// Follows a link the way a Home tile, a notification or search does.
Future<void> follow(WidgetTester t, String key) async {
  School.of(t.element(find.byType(Scaffold).first)).openSection(key);
  for (var i = 0; i < 3; i++) {
    await t.pump(const Duration(milliseconds: 400));
  }
}

const owner = Who('owner on the staff', owner: true, me: {'staff'}, dests: [], people: [], admin: [], finance: [], academics: []);
const phone = Size(390, 844), wide = Size(1280, 800);

void main() {
  /// Every key that points somewhere, old and new, and what its page is.
  final links = <String, (Type, String?)>{
    // People
    'students': (StudentsArea, null),
    'people': (StaffPlace, 'Subordinate'),
    'staff': (StaffPlace, 'Subordinate'),
    'teachers': (StaffPlace, 'Teacher 1'),
    'invites': (StaffPlace, 'Invited Person'),
    'departments': (DepartmentsPlace, 'Sciences'),
    'guardians': (GuardiansPlace, 'Guardian 1'),
    'roles': (RolesPlace, 'Class teacher'),
    'people.roles.permissions': (RolesPlace, 'Class teacher'),
    'people.roles.assignments': (RolesPlace, 'Class teacher'),
    // Administration
    'health': (HealthArea, null),
    'discipline': (DisciplineArea, null),
    'history': (AuditPage, null),
    'school': (AdminPlace, null),
    'settings': (SettingsPlace, 'Teaching days'),
    'admin.settings': (SettingsPlace, 'Teaching days'),
    'finance.settings': (SettingsPlace, 'Rules'),
    'academics.subjects': (SettingsPlace, 'Subjects of each grade'),
    'settings.finance': (SettingsPlace, 'Rules'),
    'people.staff.invites': (StaffPlace, 'Invited Person'),
    'admin.health': (HealthArea, null),
    // Notices
    'notices': (NoticesPlace, null),
    'notices.sent': (NoticesPlace, 'Sent'),
    // Finance
    'pay': (StaffPayPage, 'MY PAYSLIPS'),
    'requests': (RequestsTabOrPage, null),
    'fees': (FinanceScreen, null),
    'finance': (FinanceScreen, null),
    'finance.expenses': (FinanceScreen, null),
    // Academics, and the sections of the current term
    'academics': (AcademicsScreen, null),
    'terms': (TermsArea, null),
    'timetable': (TermsArea, null),
    'exams': (ExamsArea, null),
    'grades': (GradesArea, null),
  };

  for (final (label, size) in [('phone', phone), ('wide', wide)]) {
    shellTest('every old and new link leads to its page ($label)', (t) async {
        final s = schoolOf(owner, full: true);
      // an owner on the staff: Pay exists for them
      await pumpShell(t, s.id, size: size);
      expect(find.byType(TodayScreen), findsOneWidget);
      for (final e in links.entries) {
        await follow(t, e.key);
        expect(t.takeException(), isNull, reason: e.key);
        if (e.value.$1 == RequestsTabOrPage) {
          expect(find.byType(FinanceScreen), findsOneWidget, reason: e.key);
        } else {
          expect(find.byType(e.value.$1), findsWidgets, reason: '${e.key} leads to ${e.value.$1}');
        }
        final word = e.value.$2;
        if (word != null) expect(find.textContaining(word), findsWidgets, reason: '${e.key} shows "$word"');
        // back to Home for the next one
        await goHome(t, size);
      }
    });
  }

  shellTest('a link to what a person has no menu for lands on Home', (t) async {
    final w = whos.firstWhere((x) => x.name == 'guardian');
    final s = schoolOf(w);
    await pumpShell(t, s.id);
    for (final k in ['students', 'roles', 'health', 'history', 'pay', 'requests', 'finance', 'people', 'terms', 'exams', 'nothing-like-this']) {
      await follow(t, k);
      expect(t.takeException(), isNull, reason: k);
      expect(find.byType(TodayScreen), findsOneWidget, reason: '$k is nothing this person may open');
    }
    // 'school' is Notices for someone with no Administration
    await follow(t, 'school');
    expect(find.byType(NoticesPlace), findsOneWidget);
    expect(find.byType(AdminPlace), findsNothing);
  });

  shellTest('access that ends while the app is open is told by name, and the menu is gone', (t) async {
    final w = whos.firstWhere((x) => x.name == 'bursar');
    final s = schoolOf(w, full: true);
    await pumpShell(t, s.id);
    // the first Ready came before the page; the school now sends a Ready with nothing for Finance and Settings
    expect(find.text('Finance'), findsWidgets);
    s.store.putJson('ready:${s.id}', {
      'owner': false,
      'can': [for (final (tbl, a) in w.can.where((x) => x.$1 == 'students' || x.$1 == 'guardians')) Grant(shellCat.table(tbl)!.id, shellCat.table(tbl)!.action(a)!.id, Scope.school, null, null, null).toJson()],
    });
    s.db.touch({'_ready'});
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('Your access to'), findsOneWidget);
    expect(find.textContaining('Finance'), findsWidgets);
    expect(find.textContaining('Settings'), findsWidgets);
    final a = School.of(t.element(find.byType(Scaffold).first)).access;
    expect([for (final d in destsFor(a)) d.key], isNot(contains('finance')));
    expect([for (final d in destsFor(a)) d.key], isNot(contains('settings')));
    await t.pump(const Duration(seconds: 10));
  });

  shellTest('on a phone People and Administration have a bar of their own, the main bar is hidden, and Back goes home', (t) async {
    await pumpShell(t, schoolOf(owner, full: true).id);
    expect(find.text('Home'), findsOneWidget, reason: 'the main bar');
    for (final (key, tabs) in [('people', ['Students', 'Staff', 'Guardians', 'Departments', 'Roles']), ('admin', ['Health', 'Discipline', 'History'])]) {
      await follow(t, key);
      for (final x in tabs) {
        expect(find.text(x), findsWidgets, reason: x);
      }
      expect(find.text('Home'), findsNothing, reason: 'the main bar is not shown twice');
      expect(find.byTooltip('Home').evaluate().length + find.byTooltip('Back').evaluate().length, 1, reason: 'one back button: to where it came from, which is Home');
      await systemBack(t);
      expect(find.byType(TodayScreen), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
    }
  });

  shellTest('on a wide screen the tabs are rows of the sidebar and the sidebar rows open directly', (t) async {
    await pumpShell(t, schoolOf(owner, full: true).id, size: wide);
    await follow(t, 'people');
    for (final x in ['Students', 'Teachers', 'Subordinate staff', 'Guardians', 'Departments', 'Roles']) {
      expect(find.text(x), findsWidgets, reason: x);
    }
    expect(find.byKey(const ValueKey('nav-people.guardians')), findsOneWidget, reason: 'the tabs are rows inside People');
    await t.tap(find.byKey(const ValueKey('nav-people.guardians')));
    await t.pumpAndSettle();
    expect(find.byType(GuardiansPlace), findsOneWidget);
    await follow(t, 'teachers');
    expect(find.text('Subordinate'), findsNothing, reason: 'the sidebar shows the parts, the page leaves out its own row');
    // a click on a sidebar row opens it, whatever is open
    for (final (row, page) in [('Administration', AdminPlace), ('Notices', NoticesPlace), ('Finance', FinanceScreen), ('Academics', AcademicsScreen), ('People', PeoplePlace), ('Settings', SettingsPlace)]) {
      await t.tap(find.descendant(of: find.byKey(ValueKey('nav-${{'Administration': 'admin', 'Notices': 'notices', 'Finance': 'finance', 'Academics': 'academics', 'People': 'people', 'Settings': 'settings'}[row]}')), matching: find.text(row)));
      for (var i = 0; i < 3; i++) {
        await t.pump(const Duration(milliseconds: 400));
      }
      expect(find.byType(page), findsOneWidget, reason: row);
    }
    expect(t.takeException(), isNull);
  });

  group('an open menu switches tab when a link asks', () {
    for (final (label, size) in [('phone', phone), ('wide', wide)]) {
      shellTest('People ($label)', (t) async {
            await pumpShell(t, schoolOf(owner, full: true).id, size: size);
        await follow(t, 'students');
        expect(find.byType(StudentsArea), findsOneWidget);
        await follow(t, 'teachers');
        expect(find.byType(StaffPlace), findsOneWidget);
        expect(find.text('Teacher 1'), findsWidgets);
        expect(find.byType(StudentsArea), findsNothing);
        await follow(t, 'roles');
        expect(find.byType(RolesPlace), findsOneWidget);
        await follow(t, 'guardians');
        expect(find.byType(GuardiansPlace), findsOneWidget);
        await follow(t, 'people');
        expect(find.byType(StaffPlace), findsOneWidget);
        expect(find.text('Teacher 1'), findsNothing, reason: 'the subordinate list, not the teachers');
        // the same link twice still lands on the page
        await follow(t, 'departments');
        await follow(t, 'departments');
        expect(find.byType(DepartmentsPlace), findsOneWidget);
        expect(t.takeException(), isNull);
        // only one People is open
        expect(find.byType(PeoplePlace), findsOneWidget);
      });

      shellTest('Administration ($label)', (t) async {
            await pumpShell(t, schoolOf(owner, full: true).id, size: size);
        await follow(t, 'health');
        expect(find.byType(HealthArea), findsOneWidget);
        await follow(t, 'discipline');
        expect(find.byType(DisciplineArea), findsOneWidget);
        expect(find.byType(HealthArea), findsNothing);
        await follow(t, 'history');
        expect(find.byType(AuditPage), findsOneWidget);
        expect(find.byType(AdminPlace), findsOneWidget, reason: 'one Administration, not several');
        expect(t.takeException(), isNull);
      });
    }
  });

  group('every destination opens and leaves again with the system Back button', () {
    for (final (label, size) in [('phone', phone), ('wide', wide)]) {
      for (final w in [owner, ...whos]) {
        shellTest('${w.name} ($label)', (t) async {
                final s = schoolOf(w, full: true);
          await pumpShell(t, s.id, size: size);
          final a = School.of(t.element(find.byType(Scaffold).first)).access;
          for (final d in destsFor(a)) {
            await follow(t, d.key);
            expect(t.takeException(), isNull, reason: d.key);
            // someone with only Home has no page of their own for their children: Home is that page
            if (!(d.key == 'children' && find.byType(TodayScreen).evaluate().isNotEmpty)) expect(find.byType(TodayScreen), findsNothing, reason: '${d.key} opened');
            var tries = 0;
            // Back until Home (a tab, then the page it was opened from): never an exception, never stuck
            while (find.byType(TodayScreen).evaluate().isEmpty && tries++ < 4) {
              await systemBack(t);
              expect(t.takeException(), isNull, reason: 'Back from ${d.key}');
            }
            expect(find.byType(TodayScreen), findsOneWidget, reason: 'Back from ${d.key} reaches Home');
          }
        });
      }
    }
  });

  group('each menu at each size, empty and full, with big text', () {
    final sizes = {'390': (const Size(390, 844), 1.0), '390 big text': (const Size(390, 844), 2.0), '320 big text': (const Size(320, 640), 2.0), '1280': (const Size(1280, 800), 1.0)};
    for (final w in whos) {
      for (final e in sizes.entries) {
        for (final full in [false, true]) {
          shellTest('${w.name} · ${e.key} · ${full ? 'full' : 'empty'}', (t) async {
                    await pumpShell(t, schoolOf(w, full: full, published: full).id, size: e.value.$1, text: e.value.$2);
            expect(t.takeException(), isNull, reason: 'Home');
            final a = School.of(t.element(find.byType(Scaffold).first)).access;
            for (final d in destsFor(a)) {
              if (d.key == 'people') {
                for (final tab in peopleTabKeys(a)) {
                  await follow(t, 'people.$tab');
                  expect(t.takeException(), isNull, reason: 'People $tab');
                }
              } else if (d.key == 'admin') {
                for (final tab in adminTabKeys(a)) {
                  await follow(t, 'admin.$tab');
                  expect(t.takeException(), isNull, reason: 'Administration $tab');
                }
              } else if (d.key == 'settings') {
                for (final p in settingsPartsFor(a)) {
                  await follow(t, 'settings.${p.key}');
                  expect(t.takeException(), isNull, reason: 'Settings ${p.key}');
                }
              } else if (d.key == 'finance') {
                for (final tab in financeTabs(a)) {
                  await follow(t, 'finance.$tab');
                  expect(t.takeException(), isNull, reason: 'Finance $tab');
                }
              } else {
                await follow(t, d.key);
                expect(t.takeException(), isNull, reason: d.key);
              }
              await goHome(t, e.value.$1);
            }
          });
        }
      }
    }
  });
}

/// A marker for the Requests link: Finance for someone who handles money, the page for someone who does not.
class RequestsTabOrPage {}

/// Back to Home from wherever a link went.
Future<void> goHome(WidgetTester t, Size size) async {
  var tries = 0;
  while (find.byType(TodayScreen).evaluate().isEmpty && tries++ < 5) {
    await systemBack(t);
  }
  if (find.byType(TodayScreen).evaluate().isEmpty) {
    // wide: Home is a row of the sidebar
    final home = find.text('Home');
    if (home.evaluate().isNotEmpty) {
      await t.tap(home.first);
      await t.pump(const Duration(milliseconds: 600));
    }
  }
}
