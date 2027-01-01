// "Remind me tomorrow" on Home and on the Invites tab, and the Invites tab of People > Staff: the reminder sleeps for a day on this device
// for this person, wakes by itself, does not wake early for a new invite, and comes back only while invites are still waiting. Reminders that
// need a decision never sleep. A clock is given where the clock matters.
import 'package:eduxal_school/data/access.dart' show Access;
import 'package:eduxal_school/data/snooze.dart';
import 'package:eduxal_school/screens/people_tabs.dart';
import 'package:eduxal_school/screens/staff_invites.dart';
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/ui/snooze_button.dart';
import 'package:eduxal_school/ui/today_items.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart' show idOf;
import 'support/shell_kit.dart';

const _day = 86400000;
const _owner = Who('owner', owner: true, me: {'staff'}, dests: []);

/// A school with an owner and [n] invites sent [daysAgo] days ago.
dynamic _school(int n, {int daysAgo = 5}) {
  final s = schoolOf(_owner);
  final now = DateTime.now().millisecondsSinceEpoch;
  for (var i = 0; i < n; i++) {
    insertRow(s.db, 'users', {'id': idOf(200 + i), 'name': 'Invited ${i + 1}', 'phone': '+25473000000$i'});
    insertRow(s.db, 'memberships', {'user': idOf(200 + i), 'status': 0, 'created': now - daysAgo * _day});
  }
  s.db.touch({'users', 'memberships'});
  return s;
}

TodayItem? _invites(dynamic s) {
  final d = computeToday(s.db, Access0.of(s.db, _owner), school: s.id as String);
  return d.needs.where((x) => x.go == Go.invites).firstOrNull;
}

void main() {
  group('the snooze, with a clock', () {
    shellTest('sleeps for 24 hours, then wakes by itself', (t) async {
      final s = _school(2);
      expect(_invites(s), isNotNull, reason: 'invites sent 5 days ago are on Home');
      final at = DateTime(2027, 3, 4, 9, 40).millisecondsSinceEpoch;
      final until = snooze(s.id, 'invites', now: at);
      expect(until - at, 24 * 3600 * 1000);
      expect(snoozedUntil(s.id, 'invites', now: at + 23 * 3600 * 1000), until, reason: 'still asleep 23 hours later');
      expect(isSnoozed(s.id, 'invites', now: until - 1), isTrue);
      expect(isSnoozed(s.id, 'invites', now: until), isFalse, reason: 'awake at the minute');
      expect(isSnoozed(s.id, 'invites', now: until + 1), isFalse);
      // in real time it has just been put to sleep, so Home leaves it out
      snooze(s.id, 'invites');
      expect(_invites(s), isNull, reason: 'gone from Home while it sleeps');
      // the day is over (the stored time is in the past): it is back
      session.user.put('snooze:invites:${s.id}', '${DateTime.now().millisecondsSinceEpoch - 1}');
      expect(_invites(s), isNotNull, reason: 'back after 24 hours');
    });

    shellTest('a new invite does not wake it early; with no invite left it does not come back', (t) async {
      final s = _school(1);
      snooze(s.id, 'invites');
      final now = DateTime.now().millisecondsSinceEpoch;
      insertRow(s.db, 'users', {'id': idOf(230), 'name': 'Newer', 'phone': '+254740000000'});
      insertRow(s.db, 'memberships', {'user': idOf(230), 'status': 0, 'created': now - 6 * _day});
      expect(_invites(s), isNull, reason: 'a newer invite leaves it asleep');
      // the day is over but everyone accepted or was cancelled: nothing to say, so nothing comes back
      session.user.put('snooze:invites:${s.id}', '${now - 1}');
      s.db.execute('DELETE FROM memberships WHERE status = 0');
      expect(_invites(s), isNull);
      // and another school, or another kind of reminder, is not put to sleep by it
      snooze(s.id, 'invites');
      expect(isSnoozed('another-school', 'invites'), isFalse);
      expect(isSnoozed(s.id, 'timetable'), isFalse);
      wake(s.id, 'invites');
      expect(isSnoozed(s.id, 'invites'), isFalse);
    });

    shellTest('only reminders may sleep: a decision never has the button', (t) async {
      final s = schoolOf(_owner, full: true);
      final d = computeToday(s.db, Access0.of(s.db, _owner), school: s.id);
      expect(d.needs, isNotEmpty);
      for (final x in [...d.needs, ...d.rejected, ...d.updates]) {
        if (x.snooze != null) {
          expect(snoozeKinds, contains(x.snooze), reason: x.title);
          expect(const {Go.invites, Go.term, Go.timetable, Go.payments}, contains(x.go), reason: '${x.title} only reminds');
        }
      }
      for (final x in d.needs.where((x) => const {Go.incident, Go.visit, Go.waivers, Go.register, Go.transfer, Go.comments, Go.review, Go.scan, Go.pay}.contains(x.go))) {
        expect(x.snooze, isNull, reason: '${x.title} needs a decision');
      }
      expect(d.needs.any((x) => x.go == Go.incident), isTrue, reason: 'the test school has an incident to decide');
    });
  });

  group('Home', () {
    for (final (label, size) in [('phone', const Size(390, 2000)), ('wide', const Size(1280, 2400))]) {
      shellTest('the reminder has the button; it goes, says when it is back, and the tab can wake it ($label)', (t) async {
        final s = _school(2);
        await pumpShell(t, s.id, size: size);
        expect(find.text('2 invites not accepted'), findsOneWidget);
        expect(find.byKey(const Key('snooze-invites')), findsOneWidget);
        expect(t.getSize(find.byKey(const Key('snooze-invites'))).shortestSide, greaterThanOrEqualTo(44), reason: 'a target of 44');
        await t.tap(find.byKey(const Key('snooze-invites')));
        await t.pump(const Duration(milliseconds: 600));
        expect(find.text('2 invites not accepted'), findsNothing, reason: 'gone from Home');
        expect(find.textContaining('It comes back tomorrow at'), findsOneWidget, reason: 'the toast says when');
        expect(t.takeException(), isNull);
        // the Invites tab says until when it sleeps, and wakes it
        School.of(t.element(find.byType(Scaffold).first)).openSection('people.staff.invites');
        for (var i = 0; i < 4; i++) {
          await t.pump(const Duration(milliseconds: 400));
        }
        expect(find.byType(StaffPlace), findsOneWidget);
        expect(find.textContaining('sleeps until tomorrow at'), findsOneWidget);
        await t.tap(find.byKey(const Key('invites-wake')));
        await t.pump(const Duration(milliseconds: 600));
        expect(find.textContaining('sleeps until'), findsNothing);
        expect(find.textContaining('2 invites not accepted yet'), findsOneWidget);
        expect(isSnoozed(s.id as String, 'invites'), isFalse);
        expect(_invites(s), isNotNull, reason: 'back on Home');
      });
    }

    shellTest('Undo in the toast brings the reminder back at once', (t) async {
      final s = _school(1);
      await pumpShell(t, s.id, size: const Size(390, 2000));
      await t.tap(find.byKey(const Key('snooze-invites')));
      await t.pump(const Duration(milliseconds: 600));
      expect(isSnoozed(s.id as String, 'invites'), isTrue);
      await t.tap(find.text('Undo'));
      await t.pump(const Duration(milliseconds: 600));
      expect(isSnoozed(s.id as String, 'invites'), isFalse);
      expect(find.text('1 invite not accepted'), findsOneWidget);
    });

    shellTest('the Home item opens the Invites tab, not the subordinate staff', (t) async {
      final s = _school(1);
      await pumpShell(t, s.id, size: const Size(390, 2000));
      await t.tap(find.text('1 invite not accepted'));
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 400));
      }
      expect(find.byType(InvitesTab), findsOneWidget);
      expect(find.text('Invited 1'), findsOneWidget);
    });
  });

  group('the Invites tab', () {
    for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 800)), ('narrow, large text', const Size(320, 640))]) {
      shellTest('lists who, the job, when; send again and cancel; choosing several works ($label)', (t) async {
        final s = _school(3, daysAgo: 2);
        await pumpShell(t, s.id, size: size, text: label == 'phone' ? 1 : (size.width < 400 ? 2 : 1));
        School.of(t.element(find.byType(Scaffold).first)).openSection('people.staff.invites');
        for (var i = 0; i < 4; i++) {
          await t.pump(const Duration(milliseconds: 400));
        }
        expect(find.byType(InvitesTab), findsOneWidget);
        final narrow = size.width < 400 && label != 'phone';
        for (final n in ['Invited 1', 'Invited 2', 'Invited 3']) {
          expect(find.text(n, skipOffstage: false), findsOneWidget, reason: n);
        }
        expect(find.textContaining('Sent 2 days ago', skipOffstage: false), findsWidgets);
        expect(find.byTooltip('Send again', skipOffstage: false), findsNWidgets(3));
        expect(find.byTooltip('Cancel invite', skipOffstage: false), findsNWidgets(3));
        expect(find.textContaining('3 invites', skipOffstage: false), findsWidgets);
        expect(t.takeException(), isNull, reason: 'no overflow at $label');
        if (narrow) return;
        // cancel one
        await t.tap(find.byTooltip('Cancel invite').first);
        await t.pump(const Duration(milliseconds: 400));
        await t.tap(find.text('Cancel invite').last);
        await t.pump(const Duration(milliseconds: 600));
        expect(s.db.count('SELECT count(*) FROM memberships WHERE status = 0'), 2);
        expect(t.takeException(), isNull);
      });
    }

    shellTest('the third tab has the number waiting; with none it says so and the page is not a separate one', (t) async {
      final s = _school(2, daysAgo: 1);
      await pumpShell(t, s.id);
      School.of(t.element(find.byType(Scaffold).first)).openSection('people.staff');
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 400));
      }
      expect(find.text('Invites · 2'), findsOneWidget);
      expect(find.text('Subordinate'), findsOneWidget);
      expect(find.text('Teachers'), findsOneWidget);
      s.db.execute('DELETE FROM memberships WHERE status = 0');
      s.db.touch({'memberships'});
      await t.pump(const Duration(milliseconds: 600));
      expect(find.text('Invites'), findsOneWidget, reason: 'no number with none waiting');
      await t.tap(find.text('Invites'));
      await t.pump(const Duration(milliseconds: 600));
      expect(find.text('No invites waiting'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });
}
