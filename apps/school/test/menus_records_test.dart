// The lists inside the menus: Health and Discipline over several terms (label, filter, pages), Guardians, Staff with its two
// parts, Students, Notices (Inbox and Sent), and search offering every inner page by its name.
import 'package:eduxal_school/screens/office_discipline.dart';
import 'package:eduxal_school/screens/office_health.dart';
import 'package:eduxal_school/screens/notices_tab.dart';
import 'package:eduxal_school/screens/people_tabs.dart';
import 'package:eduxal_school/screens/office_a_people.dart' show PersonPage;
import 'package:eduxal_school/screens/school_directory.dart';
import 'package:eduxal_school/screens/student_page.dart' show StudentPage;
import 'package:eduxal_school/screens/office_students.dart' show StudentsArea;
import 'package:eduxal_school/ui/kit.dart' show BackSquare;
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/ui/search.dart';
import 'dart:typed_data' show Uint8List;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart' show idOf, pumpPage;
import 'support/people_school.dart' show openPersonTab;
import 'support/shell_kit.dart';

SchoolCtx ctxOf(String who, {bool full = true, List<(String, String)>? can}) {
  final w = whos.firstWhere((x) => x.name == who);
  final s = schoolOf(w, full: full);
  return SchoolCtx(id: 'a' * 24, name: 'Test', sync: s, access: Access0.of(s.db, w, can: can), currency: 'KES', openSection: (_) {});
}

void main() {
  for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 800))]) {
    group('Health ($label)', () {
      shellTest('every visit, newest first, each with its term, and an optional filter by term', (t) async {
        final s = ctxOf('owner');
        // one in the sick bay now: what waits for action stays on top
        insertRow(s.db, 'visits', {'id': idOf(185), 'student': idOf(105), 'time': DateTime.now().millisecondsSinceEpoch - 3600000, 'complaint': 'Fever', 'outcome': 3, 'staff': idOf(130)});
        s.db.touch({'visits'});
        await pumpPage(t, s, const HealthArea(), size: size);
        expect(find.text('In the sick bay now'.toUpperCase()), findsOneWidget);
        expect(find.text('Student 6'), findsOneWidget, reason: 'in the bay');
        // all three, no term chosen
        final order = [for (final w in t.widgetList<Text>(find.byType(Text))) w.data ?? ''];
        expect(order.indexOf('Student 3'), lessThan(order.indexOf('Student 2')), reason: 'newest first');
        expect(order.indexOf('Student 2'), lessThan(order.indexOf('Student 1')));
        // the term of each visit, as a small label
        final y = DateTime.now().year;
        expect(find.text('Term II $y'), findsOneWidget);
        expect(find.text('Term I $y'), findsOneWidget);
        expect(find.text('Term III ${y - 1}'), findsOneWidget);
        // the filter
        await t.tap(find.byTooltip('Filter').first);
        await t.pumpAndSettle();
        await t.tap(find.text('Term').first);
        await t.pumpAndSettle();
        await t.tap(find.text('Term I ${DateTime.now().year}').last);
        await t.pumpAndSettle();
        if (label == 'phone') {
          await t.tap(find.text('Done'));
          await t.pumpAndSettle();
        }
        expect(find.text('Student 2'), findsOneWidget);
        expect(find.text('Student 3'), findsNothing);
        expect(find.text('Student 1'), findsNothing);
        expect(find.text('Student 6'), findsOneWidget, reason: 'the sick bay stays, whatever the filter');
        // Clear takes the filter off
        await t.tap(find.text('Clear'));
        await t.pumpAndSettle();
        expect(find.text('Student 3'), findsOneWidget);
        expect(find.text('Student 1'), findsOneWidget);
        expect(t.takeException(), isNull);
      });

      shellTest('a long list loads in pages of 100 with Show more', (t) async {
        final s = ctxOf('owner');
        final now = DateTime.now().millisecondsSinceEpoch;
        for (var i = 0; i < 130; i++) {
          insertRow(s.db, 'visits', {'id': Uint8List.fromList([...List.filled(8, 7), 0, 0, i ~/ 256, i % 256]), 'student': idOf(100), 'time': now - (10 + i) * 60000, 'complaint': 'Cough', 'outcome': 0, 'staff': idOf(130)});
        }
        s.db.touch({'visits'});
        await pumpPage(t, s, const HealthArea(), size: size);
        await t.drag(label == 'phone' ? find.byType(ListView).first : find.byType(SingleChildScrollView).first, const Offset(0, -12000));
        await t.pumpAndSettle();
        expect(find.text('100 shown'), findsOneWidget);
        await t.ensureVisible(find.text('Show more'));
        await t.tap(find.text('Show more'));
        await t.pumpAndSettle();
        expect(find.text('Show more'), findsNothing, reason: 'all 133 are loaded now');
        expect(t.takeException(), isNull);
      });
    });

    group('Discipline ($label)', () {
      shellTest('every incident, newest first, with its term and a filter; what waits for a decision stays on top', (t) async {
        final s = ctxOf('owner');
        await pumpPage(t, s, const DisciplineArea(), size: size);
        expect(find.text('Waiting for a decision'.toUpperCase()), findsOneWidget);
        expect(find.textContaining('Incident 2'), findsWidgets, reason: 'the one with no decision is on top');
        expect(find.text('INCIDENTS'), findsOneWidget);
        final y = DateTime.now().year;
        for (final term in ['Term II $y', 'Term I $y', 'Term III ${y - 1}']) {
          expect(find.textContaining(term), findsWidgets, reason: term);
        }
        await t.ensureVisible(find.byTooltip('Filter').last);
        await t.tap(find.byTooltip('Filter').last);
        await t.pumpAndSettle();
        await t.tap(find.text('Term').first);
        await t.pumpAndSettle();
        await t.tap(find.text('Term III ${y - 1}').last);
        await t.pumpAndSettle();
        if (label == 'phone') {
          await t.tap(find.text('Done'));
          await t.pumpAndSettle();
        }
        expect(find.textContaining('Term III ${y - 1}'), findsWidgets);
        expect(find.textContaining('Term I $y'), findsNothing, reason: 'the list is of that term only; Term I and Term II are not named');
        expect(find.textContaining('Term II $y'), findsNothing);
        expect(t.takeException(), isNull);
      });
    });
  }

  group('Guardians', () {
    for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 800))]) {
      shellTest('each with their children and class, whether in the app, a phone for those who may see it, and search ($label)', (t) async {
        final s = ctxOf('head');
        await pumpPage(t, s, const GuardiansPlace(), size: size);
        expect(find.text('Guardian 1'), findsOneWidget);
        expect(find.textContaining('Student 1 (7 Blue)'), findsOneWidget);
        expect(find.textContaining('Student 4 (7 Blue)'), findsOneWidget, reason: 'two children');
        expect(find.textContaining('In the app'), findsWidgets, reason: 'in the app');
        expect(find.textContaining('0710 •••'), findsWidgets, reason: 'the head holds guardians.contact');
        // by a child's name
        await t.enterText(find.byType(TextField).first, 'Student 2');
        await t.pumpAndSettle();
        expect(find.text('Guardian 2'), findsOneWidget);
        expect(find.text('Guardian 1'), findsNothing);
        await t.enterText(find.byType(TextField).first, 'guardian 3');
        await t.pumpAndSettle();
        expect(find.text('Guardian 3'), findsOneWidget);
        expect(find.text('Guardian 2'), findsNothing);
        expect(t.takeException(), isNull);
      });
    }

    shellTest('no phone without guardians.contact or users.contact', (t) async {
      final s = ctxOf('head', can: const [('guardians', 'list'), ('students', 'list')]);
      await pumpPage(t, s, const GuardiansPlace());
      expect(find.text('Guardian 1'), findsOneWidget);
      expect(find.textContaining('0710'), findsNothing);
      expect(find.textContaining('+2547100'), findsNothing);
      final with_ = ctxOf('head', can: const [('guardians', 'list'), ('users', 'contact')]);
      await pumpPage(t, with_, const GuardiansPlace());
      expect(find.textContaining('0710 •••'), findsWidgets, reason: 'users.contact does as well');
    });

    shellTest('tapping a guardian opens their own page, with all their children; a child opens from it', (t) async {
      final s = ctxOf('head');
      await pumpPage(t, s, const GuardiansPlace());
      await t.tap(find.text('Guardian 1'));
      await t.pumpAndSettle();
      expect(find.byType(PersonPage), findsOneWidget, reason: 'the guardian, not a choice between their children');
      await openPersonTab(t, 'Children');
      expect(find.text('Student 4'), findsOneWidget);
      expect(find.text('Student 1'), findsOneWidget);
      await t.tap(find.text('Student 4'));
      await t.pumpAndSettle();
      expect(find.byType(StudentPage), findsOneWidget, reason: 'the child opened, over the guardian');
      expect(t.takeException(), isNull);
    });

    shellTest('without the right to open a student, tapping a guardian does nothing', (t) async {
      final cant = ctxOf('head', can: const [('guardians', 'list')]);
      await pumpPage(t, cant, const GuardiansPlace());
      await t.tap(find.text('Guardian 2'));
      await t.pumpAndSettle();
      expect(find.byType(GuardiansPlace), findsOneWidget);
      expect(find.textContaining('Student 2 (7 Blue)'), findsOneWidget, reason: 'no sheet, no page: the list as it was');
    });
  });

  group('Staff', () {
    for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 800))]) {
      shellTest('Subordinate, Teachers and Invites with their count, + adds what the open part lists ($label)', (t) async {
        final s = ctxOf('owner');
        await pumpPage(t, s, StaffPlace(sub: 'subordinate'), size: size);
        expect(find.text('Subordinate'), findsOneWidget);
        expect(find.text('Teachers'), findsOneWidget);
        expect(find.text('Teacher 3'), findsOneWidget, reason: 'the cook is on the staff and not a teacher');
        expect(find.text('Test Person'), findsOneWidget, reason: 'an owner with no staff record is listed');
        expect(find.text('Teacher 1'), findsNothing);
        expect(find.text('Invites · 1'), findsOneWidget, reason: 'the third tab, with the number waiting');
        expect(find.byTooltip('Add someone'), findsOneWidget);
        await t.tap(find.text('Teachers'));
        await t.pumpAndSettle();
        expect(find.text('Teacher 1'), findsOneWidget);
        expect(find.text('Teacher 2'), findsOneWidget);
        expect(find.text('Teacher 3'), findsNothing);
        expect(find.byTooltip('Add a teacher'), findsOneWidget);
        // the invites are a tab of this page, not a page of their own
        await t.tap(find.text('Invites · 1'));
        await t.pumpAndSettle();
        expect(find.text('Invited Person'), findsOneWidget);
        expect(find.text('Teacher 1'), findsNothing);
        expect(find.byTooltip('Add someone'), findsOneWidget);
        expect(find.byTooltip('Send again'), findsOneWidget);
        expect(find.byTooltip('Cancel invite'), findsOneWidget);
        expect(find.byKey(const Key('invites-snooze')), findsOneWidget);
        expect(find.byType(StaffPlace), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }

    shellTest('someone who may list the staff but not keep it sees the same two parts to read, with search and no buttons', (t) async {
      final s = ctxOf('class teacher', can: const [('staff', 'list')]);
      expect(s.access.officeAreas, isEmpty);
      await pumpPage(t, s, StaffPlace(sub: 'subordinate'));
      expect(find.text('Subordinate'), findsOneWidget);
      expect(find.text('Teachers'), findsOneWidget);
      expect(find.text('Teacher 3'), findsOneWidget);
      expect(find.textContaining('Invites'), findsNothing);
      expect(find.byTooltip('Add someone'), findsNothing);
      await t.enterText(find.byType(TextField).first, 'cook');
      await t.pumpAndSettle();
      expect(find.text('Teacher 3'), findsOneWidget);
      await t.enterText(find.byType(TextField).first, '');
      await t.pumpAndSettle();
      await t.tap(find.text('Teachers'));
      await t.pumpAndSettle();
      expect(find.text('Teacher 1'), findsOneWidget);
      expect(find.byTooltip('Add a teacher'), findsNothing);
      await t.enterText(find.byType(TextField).first, 'teacher 2');
      await t.pumpAndSettle();
      expect(find.text('Teacher 1'), findsNothing);
      expect(find.text('Teacher 2'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });

  group('Students', () {
    shellTest('the full list for those who run students, otherwise the directory with no back button of its own', (t) async {
      final s = ctxOf('owner');
      await pumpPage(t, s, const StudentsPlace());
      expect(find.byType(StudentsArea), findsOneWidget);
      final c = ctxOf('class teacher');
      await pumpPage(t, c, const StudentsPlace());
      expect(find.byType(StudentsArea), findsNothing);
      expect(find.byType(DirectoryPage), findsOneWidget);
      expect(find.text('Student 1'), findsOneWidget);
      expect(find.byType(BackSquare), findsNothing);
      expect(find.byType(BackButton), findsNothing);
      expect(t.takeException(), isNull);
    });
  });

  group('Notices', () {
    for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 800))]) {
      shellTest('everyone reads theirs, and reading marks it read ($label)', (t) async {
        final s = ctxOf('guardian');
        insertRow(s.db, 'notices', {'id': idOf(175), 'title': 'Open day', 'body': 'Saturday', 'audience': 0, 'published': DateTime.now().millisecondsSinceEpoch, 'staff': idOf(130), 'created': 1, 'updated': 1});
        s.db.touch({'notices'});
        await pumpPage(t, s, const NoticesPlace(), size: size);
        expect(find.text('Inbox'), findsNothing, reason: 'a reader has no Inbox and Sent: just the notices');
        expect(find.text('Sent'), findsNothing);
        expect(find.text('Open day'), findsOneWidget);
        expect(s.db.count('SELECT count(*) FROM reads'), 0);
        await t.tap(find.text('Open day'));
        await t.pumpAndSettle();
        expect(s.db.count('SELECT count(*) FROM reads'), 1, reason: 'reading marks it read');
        expect(t.takeException(), isNull);
      });

      shellTest('those who write get Inbox and Sent; Sent has the drafts, the readers and Write ($label)', (t) async {
        final s = ctxOf('head');
        await pumpPage(t, s, const NoticesPlace(), size: size);
        expect(find.text('Inbox'), findsWidgets);
        expect(find.text('Sent'), findsWidgets);
        expect(find.text('Sports day'), findsOneWidget);
        await t.tap(find.text('Sent').first);
        await t.pumpAndSettle();
        expect(find.text('A draft'), findsOneWidget);
        expect(find.text('DRAFTS'), findsOneWidget);
        expect(find.textContaining('have read it'), findsOneWidget);
        expect(find.byTooltip('Write'), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }
  });

  group('search', () {
    shellTest('offers every inner page by its new name', (t) async {
      final s = ctxOf('owner');
      for (final (q, want) in [
        ('guardians', 'Open Guardians'),
        ('teachers', 'Open Teachers'),
        ('subordinate', 'Open Subordinate staff'),
        ('departments', 'Open Departments'),
        ('permissions', 'Open Permissions'),
        ('assignments', 'Open Assignments'),
        ('settings', 'Open Settings'),
        ('health', 'Open Health'),
        ('discipline', 'Open Discipline'),
        ('history', 'Open History'),
        ('overview', 'Open Dashboard'),
        ('salaries', 'Open Payroll'),
        ('grades', 'Open Grades this term'),
        ('timetable', 'Open Timetable this term'),
        ('inbox', 'Open Inbox'),
        ('sent', 'Open Sent notices'),
        ('administration', 'Open Administration'),
        ('people', 'Open People'),
        ('academics', 'Open Academics'),
        ('finance', 'Open Finance'),
        ('notices', 'Open Notices'),
      ]) {
        final titles = [for (final h in search(s, q)) h.title];
        expect(titles, contains(want), reason: 'searching "$q"');
      }
      // and nothing is offered under an old name
      final all = {for (final q in ['roles', 'staff', 'school', 'money', 'pay', 'requests', 'students', 'terms']) ...[for (final h in search(s, q)) h.title]};
      expect(all.any((x) => x.contains('Roles and access') || x == 'School notices' || x.contains('Money')), isFalse);
      expect(all, contains('Open Roles'));
    });

    shellTest('a person is offered only what they may open', (t) async {
      final s = ctxOf('guardian');
      final titles = {for (final q in ['guardians', 'settings', 'health', 'permissions', 'overview', 'inbox', 'notices']) ...[for (final h in search(s, q)) h.title]};
      expect(titles, contains('Open Inbox'));
      expect(titles, isNot(contains('Open Guardians')));
      expect(titles, isNot(contains('Open Settings')));
      expect(titles, isNot(contains('Open Health')));
      expect(titles, isNot(contains('Open Permissions')));
    });
  });
}
