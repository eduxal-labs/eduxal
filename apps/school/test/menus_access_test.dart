// What each kind of person gets in the main menus: exactly which destinations, which tabs of People, Administration and
// Finance, which sections of a term. And what Finance holds for a bursar, for a teacher and for someone with nothing.
import 'package:eduxal_school/screens/academics.dart';
import 'package:eduxal_school/screens/finance.dart';
import 'package:eduxal_school/screens/finance_data.dart';
import 'package:eduxal_school/screens/places.dart';
import 'package:eduxal_school/screens/requests.dart';
import 'package:eduxal_school/screens/staff_pay.dart';
import 'package:eduxal_school/settings/settings_parts.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/ui/shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart' show pumpPage;
import 'support/shell_kit.dart';

void main() {
  group('exactly what each person gets', () {
    for (final w in whos) {
      testWidgets(w.name, (t) async {
        await startShellTests(t);
        final s = schoolOf(w);
        final a = Access0.of(s.db, w);
        expect([for (final d in destsFor(a)) d.key], w.dests, reason: 'destinations');
        expect(peopleTabKeys(a), w.people, reason: 'People');
        expect(adminTabKeys(a), w.admin, reason: 'Administration');
        expect([for (final p in settingsPartsFor(a)) p.key], w.settings, reason: 'Settings');
        expect(financeTabs(a), w.finance, reason: 'Finance');
        expect([for (final x in termSectionsFor(a)) x.key], w.academics, reason: 'sections of a term');
        // no destination of its own for what moved into a menu, and no more than five tabs in a menu with a bar
        expect(destsFor(a).any((d) => const {'students', 'roles', 'terms', 'history', 'school', 'pay', 'requests', 'health', 'discipline'}.contains(d.key)), isFalse);
        expect(peopleTabKeys(a).length, lessThanOrEqualTo(5));
        expect(adminTabKeys(a).length, lessThanOrEqualTo(5));
        // Administration only when it has a tab; People likewise
        expect(destsFor(a).any((d) => d.key == 'admin'), w.admin.isNotEmpty);
        expect(destsFor(a).any((d) => d.key == 'settings'), w.settings.isNotEmpty);
        expect(destsFor(a).any((d) => d.key == 'people'), w.people.isNotEmpty);
        // the phone bar: Home, at most three, Academics when there is one, then More for the rest
        final bar = sectionsFor(a).map((x) => x.key).toList();
        expect(bar.first, 'today');
        expect(bar.length, lessThanOrEqualTo(5));
        if (w.dests.contains('academics')) expect(bar, contains('academics'));
        final inMore = moreDestsFor(a).map((d) => d.key).toSet();
        expect({...bar, ...inMore}.containsAll(w.dests), isTrue, reason: 'every destination is in the bar or in More');
      });
    }
  });

  group('a published timetable', () {
    testWidgets('gives Academics, opening straight on it, to a guardian and a plain staff member, and Timetable to a teacher', (t) async {
      await startShellTests(t);
      for (final name in ['guardian', 'plain staff', 'student']) {
        final w = whos.firstWhere((x) => x.name == name);
        final s = schoolOf(w, published: true);
        final a = Access0.of(s.db, w);
        expect(a.published, isTrue, reason: name);
        expect(destsFor(a).map((d) => d.key), contains('academics'), reason: name);
        expect([for (final x in termSectionsFor(a)) x.key], ['timetable'], reason: name);
        expect(onlyPublishedTimetables(a), isTrue, reason: name);
      }
      final teacher = whos.firstWhere((x) => x.name == 'teacher');
      final a = Access0.of(schoolOf(teacher, published: true).db, teacher);
      expect([for (final x in termSectionsFor(a)) x.key], ['grades', 'timetable']);
      expect(onlyPublishedTimetables(a), isFalse);
      // those who keep the timetables get all of them, whether published or not
      final owner = whos.first;
      final o = Access0.of(schoolOf(owner, published: true).db, owner);
      expect(keepsTimetables(o), isTrue);
      expect(onlyPublishedTimetables(o), isFalse);
    });

    testWidgets('a person with nothing else sees it listed, with no list of terms; others see their term\'s', (t) async {
      await startShellTests(t);
      final g = whos.firstWhere((x) => x.name == 'guardian');
      final s = schoolOf(g, published: true);
      final a = Access0.of(s.db, g);
      final ctx = SchoolCtx(id: 'a' * 24, name: 'Test', sync: s, access: a, currency: 'KES', openSection: (_) {});
      await pumpPage(t, ctx, const AcademicsScreen());
      expect(find.text('Term 1 timetable'), findsOneWidget);
      expect(find.text('PUBLISHED'), findsWidgets);
      expect(find.text('Academics'), findsNothing, reason: 'no list of terms');
    });
  });

  group('Finance', () {
    Future<SchoolCtx> ctxOf(WidgetTester t, String who) async {
      await startShellTests(t);
      final w = whos.firstWhere((x) => x.name == who);
      final s = schoolOf(w, full: true);
      return SchoolCtx(id: 'a' * 24, name: 'Test', sync: s, access: Access0.of(s.db, w), currency: 'KES', openSection: (_) {});
    }

    for (final size in [const Size(390, 844), const Size(320, 640), const Size(1280, 800)]) {
      testWidgets('a bursar has every tab and Pay, with their own pay (${size.width.toInt()})', (t) async {
        final s = await ctxOf(t, 'bursar');
        expect(hasFinance(s.access), isTrue);
        expect(hasPay(s.access), isTrue);
        await pumpPage(t, s, const FinanceScreen(), size: size);
        for (final x in ['Dashboard', 'Fees', 'Expenditure', 'Payroll', 'Procurement', 'Pay']) {
          expect(find.text(x), findsWidgets, reason: x);
        }
        await pumpPage(t, s, const FinanceScreen(tab: 'pay'), size: size);
        expect(find.text('MY PAYSLIPS'), findsOneWidget);
        expect(find.text('MY ADVANCES'), findsOneWidget);
        expect(t.takeException(), isNull);
      });

      testWidgets('a teacher has Pay and Requests only, as tabs, each with their own content (${size.width.toInt()})', (t) async {
        final s = await ctxOf(t, 'teacher');
        expect(hasFinance(s.access), isFalse);
        expect(financeTabs(s.access), ['pay', 'requests']);
        await pumpPage(t, s, const FinanceScreen(), size: size);
        expect(find.text('Pay'), findsWidgets);
        expect(find.text('Requests'), findsWidgets);
        expect(find.text('Dashboard'), findsNothing);
        expect(find.text('Fees'), findsNothing);
        expect(find.text('MY PAYSLIPS'), findsOneWidget, reason: 'opens on Pay');
        await t.tap(find.text('Requests').first);
        await t.pumpAndSettle();
        expect(find.text('No requests yet'), findsOneWidget);
        expect(find.text('MY PAYSLIPS'), findsNothing);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('someone with only requests gets just the content, no tabs; someone with only pay likewise', (t) async {
      await startShellTests(t);
      final asks = whos.firstWhere((x) => x.name == 'plain staff');
      final s = schoolOf(asks, full: true);
      // only Requests: take Pay away from them
      final onlyAsk = SchoolCtx(id: 'a' * 24, name: 'Test', sync: s, access: Access0.of(s.db, asks, can: const [('purchases', 'create')]), currency: 'KES', openSection: (_) {});
      expect(financeTabs(onlyAsk.access), ['requests']);
      await pumpPage(t, onlyAsk, const FinanceScreen());
      expect(find.text('No requests yet'), findsOneWidget);
      expect(find.text('Pay'), findsNothing, reason: 'one thing: no tabs');
      final onlyPay = SchoolCtx(id: 'a' * 24, name: 'Test', sync: s, access: Access0.of(s.db, asks, can: const [('payslips', 'mine'), ('advances', 'request')]), currency: 'KES', openSection: (_) {});
      expect(financeTabs(onlyPay.access), ['pay']);
      await pumpPage(t, onlyPay, const FinanceScreen());
      expect(find.text('MY PAYSLIPS'), findsOneWidget);
      expect(find.text('Requests'), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('someone with nothing has no Finance at all', (t) async {
      await startShellTests(t);
      final w = whos.firstWhere((x) => x.name == 'guardian');
      final a = Access0.of(schoolOf(w).db, w);
      expect(financeTabs(a), isEmpty);
      expect(destsFor(a).any((d) => d.key == 'finance'), isFalse);
      expect(hasPay(a), isFalse);
      expect(hasRequests(a), isFalse);
    });
  });
}
