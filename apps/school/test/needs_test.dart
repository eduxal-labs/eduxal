// "Needs you": the pill on Today and the red number on a school lead to what needs the person, every kind of item Today makes
// opens the place where it can be dealt with, and the number shown is the number listed.
import 'package:eduxal_core/eduxal_core.dart' show LucideIcons;
import 'package:eduxal_school/screens/home_board.dart' show NeedsPill;
import 'package:eduxal_school/screens/routes.dart';
import 'package:eduxal_school/ui/home.dart' show NeedsBadge;
import 'package:eduxal_school/ui/kit.dart' show Item, forgetOpenDialogs;
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/screens/places.dart' show resolveKey;
import 'package:eduxal_school/ui/shell.dart' show destsFor;
import 'package:eduxal_school/ui/today_items.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/harness.dart';

final now = DateTime.now().millisecondsSinceEpoch;
const day = 86400000;

/// A school with something waiting of every kind an owner of an Offline school can be asked about.
Future<SchoolCtx> busySchool({bool owner = true}) async {
  final recorded = <String>[];
  final s = await memorySchool(owner: owner, test: false, openSection: recorded.add);
  final db = s.db;
  insertRow(db, 'users', {'id': idOf(1), 'name': 'Amina Wanjiru', 'phone': '+254700000001'});
  insertRow(db, 'students', {'id': idOf(2), 'name': 'Brian Otieno', 'admission': 'A1', 'status': 0, 'created': now - day, 'updated': now});
  insertRow(db, 'terms', {'id': idOf(3), 'year': 2026, 'number': 1, 'name': 'Term 1', 'starts': now - 30 * day, 'ends': now + 30 * day, 'created': now});
  // a change the school refused
  insertRow(db, 'changes', {'id': idOf(10), 'values': '{"what":"Took the 7 Blue register"}', 'status': 3, 'error': 'closed', 'created': now - 1000});
  // fees: credit to apply, a draft fee structure, a waiver waiting, an M-Pesa prompt that failed
  insertRow(db, 'invoices', {'id': idOf(11), 'student': idOf(2), 'status': 1, 'total': 500000, 'due': now + day});
  insertRow(db, 'payments', {'id': idOf(12), 'student': idOf(2), 'status': 1, 'amount': 100000, 'paid': now - 1000});
  insertRow(db, 'structures', {'id': idOf(13), 'name': 'Term 1 fees', 'term': idOf(3), 'status': 0, 'created': now, 'updated': now});
  insertRow(db, 'waivers', {'id': idOf(14), 'student': idOf(2), 'created': now});
  insertRow(db, 'requests', {'id': idOf(15), 'student': idOf(2), 'status': 3, 'created': now - 5000, 'updated': now - 1000});
  // people: an invite nobody accepted, discipline: an incident waiting for an action, reports in draft
  insertRow(db, 'memberships', {'user': idOf(1), 'status': 0, 'created': now - 5 * day, 'updated': now});
  insertRow(db, 'incidents', {'id': idOf(16), 'student': idOf(2), 'event': idOf(17), 'status': 0, 'kind': 0, 'description': 'Fight'});
  insertRow(db, 'reports', {'id': idOf(18), 'student': idOf(2), 'status': 0});
  // a timetable draft, a student in the sick bay, a transfer held for fees, one with its code ready, a pinned notice
  insertRow(db, 'timetables', {'id': idOf(19), 'name': 'Draft', 'term': idOf(3), 'status': 0, 'created': now, 'updated': now});
  insertRow(db, 'visits', {'id': idOf(20), 'student': idOf(2), 'outcome': 3, 'time': now - 1000, 'complaint': 'Headache'});
  insertRow(db, 'transfers', {'id': idOf(21), 'student': idOf(2), 'way': 0, 'status': 1, 'created': now, 'updated': now});
  insertRow(db, 'transfers', {'id': idOf(22), 'student': idOf(2), 'way': 0, 'status': 3, 'created': now, 'updated': now, 'expires': now + day});
  insertRow(db, 'notices', {'id': idOf(23), 'title': 'Fees open', 'pinned': 1, 'published': now - 1000, 'body': 'Please pay.'});
  db.touch({'users', 'students', 'terms', 'changes', 'invoices', 'payments', 'structures', 'waivers', 'requests', 'memberships', 'incidents', 'reports', 'timetables', 'visits', 'transfers', 'notices'});
  _recorded = recorded;
  return s;
}

List<String> _recorded = [];

const invites = [
  {'id': 'bb', 'name': 'Hillside Academy', 'membership': 0},
];

class _Seen extends NavigatorObserver {
  int pushed = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previous) => pushed++;
}

void main() {
  setUp(forgetOpenDialogs);
  group('the pill', () {
    Future<void> pill(WidgetTester t, int count, {int urgent = 0, VoidCallback? onTap}) =>
        pumpPage(t, memorySchoolSync!, Padding(padding: const EdgeInsets.all(16), child: NeedsPill(count: count, urgent: urgent, onTap: onTap)), settle: false);

    testWidgets('with things waiting it is a button: arrow, ripple, label; All clear today stays plain', (t) async {
      memorySchoolSync = await memorySchool();
      final h = t.ensureSemantics();
      var taps = 0;
      await pill(t, 1, onTap: () => taps++);
      expect(find.byIcon(LucideIcons.arrowRight), findsOneWidget);
      expect(find.byType(InkWell), findsOneWidget);
      expect(find.bySemanticsLabel('1 thing needs you. Open it'), findsOneWidget);
      await t.tap(find.byKey(const Key('needsPill')));
      expect(taps, 1);
      await pill(t, 3, urgent: 2, onTap: () => taps++);
      expect(find.text('3 things need you · 2 urgent'), findsOneWidget);
      expect(find.bySemanticsLabel('3 things need you · 2 urgent. Show the list'), findsOneWidget);
      await pill(t, 0, onTap: () => taps++);
      expect(find.text('All clear today'), findsOneWidget);
      expect(find.byIcon(LucideIcons.arrowRight), findsNothing);
      await t.tap(find.text('All clear today'));
      expect(taps, 1, reason: 'nothing to open');
      h.dispose();
    });

    testWidgets('the red number on a school is a button with a label and a bigger tap area', (t) async {
      memorySchoolSync = await memorySchool();
      final h = t.ensureSemantics();
      var taps = 0;
      await pumpPage(t, memorySchoolSync!, Center(child: NeedsBadge(count: 2, school: 'Sunrise', onTap: () => taps++)));
      expect(find.bySemanticsLabel('2 things need you. Open Sunrise on them'), findsOneWidget);
      expect(t.getSize(find.byKey(const Key('schoolNeeds'))).height, greaterThanOrEqualTo(32));
      await t.tap(find.byKey(const Key('schoolNeeds')));
      expect(taps, 1);
      h.dispose();
    });
  });

  group('every kind of item Today makes leads to where it can be dealt with', () {
    testWidgets('each item, each target', (t) async {
      final s = await busySchool();
      final data = computeToday(s.db, s.access, cash: s.cash, invites: invites);
      final all = [...data.rejected, ...data.needs, ...data.updates];
      final titles = [for (final i in all) i.title];
      // the kinds this school can make (each must be there, or the test would pass by finding nothing)
      for (final want in [
        'Not applied: Took the 7 Blue register',
        'Apply 1 credit',
        'Publish 1 fee structure',
        'Approve 1 waiver',
        '1 M-Pesa prompt did not go through',
        '1 invite not accepted',
        'Decide on 1 incident',
        'Publish reports',
        'Timetable draft waiting',
        '1 student in the sick bay',
        '1 transfer held for fees',
        '1 transfer code ready',
        'Invited to Hillside Academy',
        'Fees open',
        '1 new admission',
      ]) {
        expect(titles, contains(want), reason: 'the school should have made "$want"; got $titles');
      }
      final dests = {'today', 'more', for (final d in destsFor(s.access)) d.key};
      final seen = _Seen();
      late BuildContext at;
      await pumpPage(
        t,
        s,
        Builder(builder: (c) {
          at = c;
          return const SizedBox();
        }),
        around: (app) => app,
      );
      for (final it in all) {
        _recorded.clear();
        final before = seen.pushed;
        openItem(at, it);
        await t.pumpAndSettle();
        final lands = _recorded;
        final where = '"${it.title}" (${it.go.name}, target ${it.target})';
        // it opened something here (a page or a sheet), or took the shell to a place this person can use
        final opened = find.byType(BottomSheet).evaluate().isNotEmpty || find.byType(Dialog).evaluate().isNotEmpty || Navigator.of(at).canPop();
        expect(lands.isNotEmpty || opened || it.go == Go.home, isTrue, reason: '$where leads nowhere');
        for (final k in lands) {
          // an old key is still a link: it must lead to a menu this person has (a page inside one, 'fees/todo', needs Fees)
          final base = k.contains('/') ? k.split('/').first : k;
          final ok = base == 'fees' ? s.access.officeAreas.any((a) => a.key == 'fees') : resolveKey(k, s.access, dests) != null;
          expect(ok, isTrue, reason: '$where goes to "$k", which this person cannot open');
        }
        // each item goes where it is dealt with
        final expected = switch (it.go) {
          Go.payments => ['fees/${it.target ?? 'todo'}'],
          Go.waivers => ['fees/todo'],
          Go.term => ['academics'],
          Go.timetable => ['terms'],
          Go.invites => ['people.staff.invites'],
          Go.incident => ['discipline'],
          Go.reports => ['exams'],
          Go.visit => ['health'],
          Go.transfers || Go.students => ['students'],
          _ => null,
        };
        if (expected != null) expect(lands, expected, reason: where);
        // and the key leads to the menu and tab where it is dealt with now
        final link = lands.isEmpty || lands.first.contains('/') ? null : resolveKey(lands.first, s.access, dests);
        final menu = switch (it.go) {
          Go.invites => ('people', 'staff'),
          Go.incident => ('admin', 'discipline'),
          Go.visit => ('admin', 'health'),
          Go.transfers || Go.students => ('people', 'students'),
          Go.term => ('academics', null),
          _ => null,
        };
        if (menu != null) expect((link?.dest, link?.tab), menu, reason: where);
        if (it.go == Go.invites) expect(link?.sub, 'invites', reason: where);
        if (it.go == Go.reports) expect(link?.section, 'exams', reason: where);
        if (it.go == Go.timetable) expect(link?.section, 'timetable', reason: where);
        // close whatever opened before the next
        Navigator.of(at).popUntil((r) => r.isFirst);
        await t.pumpAndSettle();
        expect(seen.pushed, before, reason: 'observer is only a guard');
      }
    });

    test('every Go value is accounted for: a new one must be given a place (and a test) before this compiles', () {
      String place(Go g) => switch (g) {
        Go.home => 'the schools list, where invitations are answered',
        Go.pay => 'the invoice to pay',
        Go.register => 'the register',
        Go.review => 'the AI marks to review',
        Go.scan => 'the scans of the work',
        Go.work => 'the work, to choose which version of a changed question its papers use',
        Go.comments => 'the report comments',
        Go.transfer => 'the transfer of a child',
        Go.transfers => 'People > Students',
        Go.students => 'People > Students',
        Go.visit => 'Administration > Health',
        Go.payments => 'Fees: To do, Structures or Payments',
        Go.waivers => 'Fees: To do',
        Go.incident => 'Administration > Discipline',
        Go.reports => 'Academics > Exams',
        Go.notice => 'the notice',
        Go.invites => 'People > Staff > Invites',
        Go.term => 'Academics, where terms are made',
        Go.timetable => 'Academics > Timetable',
        Go.rejected => 'the refused change, with Retry and Discard',
        Go.child => 'the child',
        Go.stream => 'the class',
        Go.lessons => 'Lessons',
        Go.live => 'the lesson',
        Go.task => 'the practice task',
        Go.payslip => 'the payslip that was paid',
        Go.advance => 'the Pay page, with its advances',
        Go.none => 'nowhere',
      };
      for (final g in Go.values) {
        expect(place(g), isNotEmpty);
      }
      // no item Today lists under Needs you may have Go.none: it would be a line that leads nowhere
      expect(Go.values.where((g) => place(g) == 'nowhere'), [Go.none]);
    });

    testWidgets('no item that needs the person (not an update) is without a place', (t) async {
      final s = await busySchool();
      final data = computeToday(s.db, s.access, invites: invites);
      for (final it in [...data.rejected, ...data.needs]) {
        expect(it.go, isNot(Go.none), reason: it.title);
      }
    });
  });

  group('the number shown is the number listed', () {
    testWidgets('refused changes, Needs you and invitations are all counted, by the school list, the pill and the sheet', (t) async {
      final s = await busySchool();
      final data = computeToday(s.db, s.access, invites: invites);
      final listed = data.rejected.length + data.needs.length;
      expect(listed, greaterThan(5));
      expect(needsCount(s.db, s.access), computeToday(s.db, s.access, invites: pendingInvites()).rejected.length + computeToday(s.db, s.access, invites: pendingInvites()).needs.length);
      expect(needsOf(s, invites: invites).length, listed);
      expect(data.rejected.length, 1, reason: 'the refused change is counted, not only Needs you');
      // the sheet lists exactly that many, each opening its own thing
      late BuildContext at;
      await pumpPage(t, s, Builder(builder: (c) {
        at = c;
        return const SizedBox();
      }));
      openNeeds(at, invites: invites);
      await t.pumpAndSettle();
      expect(find.text('Needs you'), findsOneWidget);
      final rows = find.descendant(of: find.byType(BottomSheet), matching: find.byType(Item));
      expect(rows, findsNWidgets(listed));
      // a tap on a row closes the list and opens that thing
      await t.tap(find.text('Not applied: Took the 7 Blue register'));
      await t.pumpAndSettle();
      expect(find.text('Why the school refused it'), findsOneWidget);
    });

    testWidgets('with exactly one thing the pill opens that very thing, and with nothing it does nothing', (t) async {
      final s = await memorySchool(test: false, openSection: _recorded.add);
      insertRow(s.db, 'changes', {'id': idOf(10), 'values': '{"what":"Took the 7 Blue register"}', 'status': 3, 'error': 'closed', 'created': now - 1000});
      s.db.touch({'changes'});
      late BuildContext at;
      await pumpPage(t, s, Builder(builder: (c) {
        at = c;
        return const SizedBox();
      }));
      expect(needsOf(s, invites: const []).length, 1);
      openNeeds(at, invites: const []);
      await t.pumpAndSettle();
      expect(find.text('Why the school refused it'), findsOneWidget, reason: 'the one thing, not a list');
      expect(find.text('Needs you'), findsNothing);
      Navigator.of(at).popUntil((r) => r.isFirst);
      await t.pumpAndSettle();
      s.db.execute('DELETE FROM changes');
      openNeeds(at, invites: const []);
      await t.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
    });
  });
}

SchoolCtx? memorySchoolSync;
