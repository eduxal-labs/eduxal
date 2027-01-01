// Edit on a computer: the lines between the boxes can be dragged by everybody (kept on the device, one arrangement for each view, and a way back to
// the automatic fit); lessons can be moved only by those who may change the timetable: to a free time, or onto another lesson of the class to swap
// them; a place that clashes is refused with the reason in words; a joint lesson moves as a whole; there is undo.
import 'dart:convert';

import 'package:eduxal_core/eduxal_core.dart' show ExSwitch;
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/school_timetable.dart';
import 'package:eduxal_school/proto/actions.pb.dart' show SlotsMove;
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/timetable/tt_arrange.dart';
import 'package:eduxal_school/timetable/tt_data.dart';
import 'package:eduxal_school/timetable/tt_grid.dart';
import 'package:eduxal_school/timetable/tt_edit.dart';
import 'package:eduxal_school/timetable/tt_move.dart';
import 'package:eduxal_school/timetable/tt_views.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show SystemMouseCursors;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/grants.dart';
import 'support/harness.dart';
import 'support/shell_kit.dart' show startShellTests;
import 'support/tt_school.dart';

/// The moves waiting to go to the school, in order.
List<SlotsMove> movesSent(dynamic s) => [
  for (final r in s.db.select('SELECT "values" FROM changes ORDER BY rowid'))
    if (jsonDecode(r['values'] as String) case {'resource': 'slots', 'name': 'move', 'args': final String a}) SlotsMove.fromBuffer(base64.decode(a)),
];

Set<int> weekdays = {1, 2, 3, 4, 5};

TtBook load(dynamic s) => TtBook.load(s.db, hexOf(Ids.tt), weekdays: [1, 2, 3, 4, 5]);

/// A mover over the book as it stands (nothing unsaved); the steps it makes go to [steps].
TtMoves mv(dynamic s, TtBook b, {List<TtMoveStep>? steps}) => TtMoves(
  s,
  b,
  hexOf(Ids.tt),
  periodNow: (slot) {
    final r = s.db.first('SELECT period FROM slots WHERE id = ?', [bytesOf(slot)]);
    return r == null ? null : hexOf(r['period']);
  },
  onStep: (x) => steps?.add(x),
);

TtLesson lesson(TtBook b, {required int day, required int starts, required String stream, bool joint = false}) => b.lessons.firstWhere((l) => l.day == day && l.starts == starts && l.streams.contains(stream) && l.isJoint == joint);

TtRow rowOf(TtLayout lay, int day, String stream) => lay.rows.firstWhere((r) => r.day == day && r.stream == stream);

TtCol col(TtLayout lay, int starts, int ends) => lay.cols.firstWhere((c) => c.starts == starts && c.ends == ends);

void main() {
  final blue = hexOf(Ids.blue), green = hexOf(Ids.green), yellow = hexOf(Ids.yellow);

  test('moving a lesson: free places are allowed and every clash is refused with its reason in words', () async {
    final s = await timetableSchool(published: false);
    final b = load(s);
    final lay = fullLayout(b);
    final m = mv(s, b);
    final maths = lesson(b, day: 1, starts: 480, stream: blue);
    // free: Thursday 10:20 for Blue and Tom
    expect(m.why(maths, rowOf(lay, 4, blue), col(lay, 620, 660)), isNull);
    // the teacher is busy: Tom teaches Yellow on Tuesday at 08:00
    final tom = m.why(maths, rowOf(lay, 2, blue), col(lay, 480, 520));
    expect(tom, contains('Tom O.'));
    expect(tom, contains('4 Yellow'));
    // the class is busy: Blue has English on Wednesday at 09:40, and the joint double at 08:00
    expect(m.why(maths, rowOf(lay, 3, blue), col(lay, 580, 620)), contains('4 Blue already has English'));
    expect(m.why(maths, rowOf(lay, 3, blue), col(lay, 480, 520)), contains('already has ABC'));
    // a break is not a lesson
    expect(m.why(maths, rowOf(lay, 4, blue), col(lay, 560, 580)), contains('break'));
    // another class's row: a lesson stays in its class
    expect(m.why(maths, rowOf(lay, 4, green), col(lay, 620, 660)), contains('own class'));
    // where it is already
    expect(m.why(maths, rowOf(lay, 1, blue), col(lay, 480, 520)), contains('already'));
    // a time that is not in the class's bell times: the lower school's time for an upper class
    expect(m.why(maths, rowOf(lay, 4, blue), col(lay, 510, 545)), contains('no lesson at 08:30'));
  });

  test('a joint lesson goes as a whole: all its classes and all its teachers must be free; a double must not run over a break', () async {
    final s = await timetableSchool(published: false);
    final b = load(s);
    final lay = fullLayout(b);
    final m = mv(s, b);
    final abc = lesson(b, day: 1, starts: 580, stream: blue, joint: true);
    expect(abc.slots.length, 12, reason: 'three classes, four members');
    // Tuesday 10:20? free for all three classes and the four teachers
    expect(m.why(abc, rowOf(lay, 2, blue), col(lay, 580, 620)), isNull);
    // Monday 08:00: Tom teaches Blue and Green maths then, and the classes have their maths
    final clash = m.why(abc, rowOf(lay, 1, blue), col(lay, 480, 520));
    expect(clash, isNotNull);
    expect(clash, anyOf(contains('Tom O.'), contains('already has Mathematics')));
    // another class's row is fine: it is the same lesson (any of its three rows)
    expect(m.why(abc, rowOf(lay, 2, yellow), col(lay, 580, 620)), isNull);
    // a double that starts before the break would run over it
    final dbl = lesson(b, day: 3, starts: 480, stream: blue, joint: true);
    expect(dbl.span, 2);
    expect(m.why(dbl, rowOf(lay, 4, blue), col(lay, 520, 560)), contains('cannot run over the break'));
    expect(m.why(dbl, rowOf(lay, 4, blue), col(lay, 620, 660)), contains('lunch'.toLowerCase()), reason: 'the second period would be the lunch');
  });

  test('a rule of the school refuses a time; two lessons of a class swap, each keeping its own length', () async {
    final s = await timetableSchool(published: false);
    final b = load(s);
    final lay = fullLayout(b);
    final m = mv(s, b);
    final maths = lesson(b, day: 1, starts: 480, stream: blue);
    expect(m.why(maths, rowOf(lay, 4, blue), col(lay, 620, 660)), isNull);
    // Tom is never to teach on Thursdays (day 4 = bit 8): a rule that must hold
    insertRow(s.db, 'limits', {'id': idOf(150), 'teacher': Ids.tom, 'mode': 0, 'days': 8, 'periods': null, 'strong': 1, 'created': now0, 'updated': now0});
    final ruled = m.why(maths, rowOf(lay, 4, blue), col(lay, 620, 660));
    expect(ruled, contains('rule of the school'));
    expect(ruled, contains('Tom O.'));
    // swap Blue's Monday maths with Blue's Wednesday English
    final english = lesson(b, day: 3, starts: 580, stream: blue);
    expect(m.why(maths, rowOf(lay, 3, blue), col(lay, 580, 620), onto: english), isNull);
    // a joint lesson does not swap
    final abc = lesson(b, day: 1, starts: 580, stream: blue, joint: true);
    expect(m.why(abc, rowOf(lay, 3, blue), col(lay, 580, 620), onto: english), contains('free time'));
    // a swap that would put a teacher in two places: Blue's maths (Tom) onto Blue's English: ok; onto a time where Tom teaches Green... Thursday
    final thu = lesson(b, day: 4, starts: 580, stream: blue);
    expect(m.why(english, rowOf(lay, 4, blue), col(lay, 580, 620), onto: thu), isNull, reason: 'English goes to Thursday 09:40, maths to Wednesday: both free');
  });

  testWidgets('a move makes a step and sends nothing; Save sends the school\'s own action for each slot, a swap changes both', (t) async {
    await startShellTests(t);
    final s = await timetableSchool(published: false);
    final b = load(s);
    final lay = fullLayout(b);
    final steps = <TtMoveStep>[];
    final m = mv(s, b, steps: steps);
    Map<String, Object?> slotOf(String id) => s.db.first('SELECT day, period FROM slots WHERE id = ?', [bytesOf(id)])!;
    final maths = lesson(b, day: 1, starts: 480, stream: blue);
    final before = slotOf(maths.slots.first);
    await t.runAsync(() => m.move(maths, rowOf(lay, 4, blue), col(lay, 620, 660)));
    expect(steps, hasLength(1));
    expect(slotOf(maths.slots.first)['day'], before['day'], reason: 'nothing is written before Save');
    expect(movesSent(s), isEmpty);
    // a joint lesson: all twelve slots are in ONE step
    final abc = lesson(b, day: 1, starts: 580, stream: blue, joint: true);
    await t.runAsync(() => m.move(abc, rowOf(lay, 2, blue), col(lay, 580, 620)));
    expect(steps, hasLength(2));
    expect(steps[1].periods.keys.toSet(), abc.slots.toSet());
    // a swap
    final english = lesson(b, day: 3, starts: 580, stream: blue);
    final e0 = slotOf(english.slots.first), m0 = slotOf(maths.slots.first);
    await t.runAsync(() => m.move(maths, rowOf(lay, 3, blue), col(lay, 580, 620), onto: english));
    expect(steps, hasLength(3));
    expect(steps[2].isSwap, isTrue);
    // Save: one action for each step
    for (final st in steps) {
      TtMoves.send(s, st);
    }
    expect(slotOf(maths.slots.first)['day'], e0['day']);
    expect(hexOf(slotOf(maths.slots.first)['period']), hexOf(e0['period']));
    expect(slotOf(english.slots.first)['day'], m0['day']);
    for (final id in abc.slots) {
      expect(slotOf(id)['day'], 2, reason: 'one slot of the joint lesson');
    }
    final swaps = movesSent(s).where((x) => x.hasOther()).toList();
    expect(movesSent(s), hasLength(3), reason: 'the first move, ONE for the whole joint lesson, one swap');
    expect(swaps, hasLength(1));
    expect([hexOf(swaps.single.id), hexOf(swaps.single.other), swaps.single.day.toInt()], [maths.slots.first, english.slots.first, 3]);
    // a refused place makes no step
    final n = steps.length;
    final refused = await t.runAsync(() => m.move(maths, rowOf(lay, 2, blue), col(lay, 480, 520)));
    expect(refused, isNull);
    expect(steps, hasLength(n));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });

  test('the arrangement is each person\'s own, for each view, and goes back to automatic', () {
    final a = const TtArrange().with_(nameW: 120, rowH: 70, cols: {'480-520': 150});
    expect(TtArrange.decode(a.encode()), a);
    expect(TtArrange.decode('not json').isAuto, isTrue);
    expect(TtArrange.decode(null).isAuto, isTrue);
    saveArrange('school', 'full', a);
    expect(loadArrange('school', 'full'), a);
    expect(loadArrange('school', 'teacher').isAuto, isTrue, reason: 'another view has its own');
    expect(loadArrange('another', 'full').isAuto, isTrue);
    saveArrange('school', 'full', TtArrange.auto);
    expect(loadArrange('school', 'full').isAuto, isTrue);
  });

  testWidgets('Edit is off when the page opens, shows only on a computer, and the lines can be dragged by anybody; the sizes are kept and can be reset', (t) async {
    await startShellTests(t);
    final s0 = await timetableSchool(owner: false);
    final s = holding(s0, [('slots', 'view', null)]);
    session.user.put('tt:view${s.id}', null);
    saveArrange(s.id, 'full', TtArrange.auto);
    await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt)), size: const Size(1600, 900));
    expect(find.text('Edit'), findsOneWidget);
    expect(t.widget<ExSwitch>(find.byType(ExSwitch)).value, isFalse, reason: 'off to begin with');
    bool grips() => find.byWidgetPredicate((w) => w is MouseRegion && w.cursor == SystemMouseCursors.resizeColumn).evaluate().isNotEmpty;
    expect(grips(), isFalse);
    expect(find.byType(Draggable<TtLesson>), findsNothing);
    await t.tap(find.byType(ExSwitch));
    await t.pumpAndSettle();
    expect(grips(), isTrue, reason: 'a person who may only read can still arrange the sizes');
    expect(find.byType(Draggable<TtLesson>, skipOffstage: false), findsNothing, reason: 'but not move lessons');
    expect(find.byTooltip('Fit the window'), findsNothing);
    // drag the right edge of the first time column wider
    final grip = find.byWidgetPredicate((w) => w is MouseRegion && w.cursor == SystemMouseCursors.resizeColumn).first;
    final before = t.getCenter(find.byKey(const ValueKey('lesson-number')).at(1)).dx;
    await t.drag(grip, const Offset(40, 0));
    await t.pumpAndSettle();
    expect(find.byTooltip('Fit the window'), findsOneWidget);
    expect(t.getCenter(find.byKey(const ValueKey('lesson-number')).at(1)).dx, greaterThan(before + 10), reason: 'the next column moved right');
    expect(loadArrange(s.id, 'full').isAuto, isTrue, reason: 'not kept before Save');
    // the names at the left
    final nameGrip = find.byWidgetPredicate((w) => w is MouseRegion && w.cursor == SystemMouseCursors.resizeColumn);
    expect(nameGrip, findsWidgets);
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    final kept = loadArrange(s.id, 'full');
    expect(kept.cols, isNotEmpty);
    // opened again, the page has the person's sizes; the switch is off again
    await t.pumpWidget(const SizedBox());
    await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt)), size: const Size(1600, 900));
    expect(t.widget<ExSwitch>(find.byType(ExSwitch)).value, isFalse);
    await t.tap(find.byType(ExSwitch));
    await t.pumpAndSettle();
    expect(find.byTooltip('Fit the window'), findsOneWidget);
    await t.tap(find.byTooltip('Fit the window'));
    await t.pumpAndSettle();
    expect(find.byTooltip('Fit the window'), findsNothing);
    expect(loadArrange(s.id, 'full').isAuto, isFalse, reason: 'fitting is a step too: kept only by Save');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(loadArrange(s.id, 'full').isAuto, isTrue);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('only those who may change the timetable can drag lessons, and only with Edit on; never on a phone', (t) async {
    await startShellTests(t);
    final s0 = await timetableSchool(owner: false, published: false);
    final reader = holding(s0, [('slots', 'view', null), ('slots', 'drafts', null), ('timetables', 'drafts', null)]);
    final changer = holding(s0, [('slots', 'view', null), ('slots', 'drafts', null), ('timetables', 'drafts', null), ('slots', 'move', null)]);
    expect(mayMoveLessons(reader), isFalse);
    expect(mayMoveLessons(changer), isTrue);
    for (final (who, expectDrag) in [(reader, false), (changer, true)]) {
      session.user.put('tt:view${who.id}', 'full');
      await pumpPage(t, who, TimetablePage(id: hexOf(Ids.tt)), size: const Size(1400, 900));
      expect(find.byType(Draggable<TtLesson>), findsNothing, reason: 'Edit is off');
      await t.tap(find.byType(ExSwitch));
      await t.pumpAndSettle();
      expect(find.byType(Draggable<TtLesson>).evaluate().isNotEmpty, expectDrag);
      expect(find.textContaining('Drag a lesson'), expectDrag ? findsOneWidget : findsNothing, reason: 'never shown what they may not do');
      await t.tap(find.byType(ExSwitch));
      await t.pumpAndSettle();
      expect(find.byType(Draggable<TtLesson>), findsNothing, reason: 'off again');
      await t.pumpWidget(const SizedBox());
    }
    await pumpPage(t, changer, TimetablePage(id: hexOf(Ids.tt)), size: const Size(390, 844));
    expect(find.text('Edit'), findsNothing);
    expect(find.byType(Draggable<TtLesson>), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('dragging a lesson: a free place takes it, a clash shows its reason and refuses', (t) async {
    await startShellTests(t);
    final s0 = await timetableSchool(published: false, owner: false);
    final s = holding(s0, [('slots', 'view', null), ('slots', 'drafts', null), ('timetables', 'drafts', null), ('slots', 'move', null)]);
    session.user.put('tt:view${s.id}', 'classes');
    session.user.put('tt:class${s.id}', null);
    await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt), stream: blue), size: const Size(1400, 900));
    await t.tap(find.byType(ExSwitch));
    await t.pumpAndSettle();
    final book = load(s);
    final lay = classLayout(book, blue);
    // the table is drawn as one, this much smaller than its normal size when the room is short
    final fit = fitTable(layout: lay, width: t.getSize(find.byType(TtGrid)).width, height: t.getSize(find.byType(TtGrid)).height, textScale: 1);
    final m = fit.m;
    final origin = t.getTopLeft(find.byType(TtGrid));
    Offset cell(int day, int starts, int ends) {
      final ci = lay.cols.indexWhere((c) => c.starts == starts && c.ends == ends);
      final ri = lay.rows.indexWhere((r) => r.day == day);
      return origin + Offset((m.nameW + m.colX[ci] + m.colW[ci] / 2) * fit.scale, (m.headH + ri * m.rowH + m.rowH / 2) * fit.scale);
    }

    Map<String, Object?> slot(TtLesson l) => s.db.first('SELECT day FROM slots WHERE id = ?', [bytesOf(l.slots.first)])!;
    final maths = lesson(book, day: 1, starts: 480, stream: blue);
    // the clash first: Tuesday 08:00, where Tom teaches Yellow
    var g = await t.startGesture(cell(1, 480, 520));
    await g.moveBy(const Offset(10, 10));
    await t.pump();
    await g.moveTo(cell(2, 480, 520));
    await t.pump();
    expect(find.byKey(const ValueKey('drag-hint')), findsOneWidget);
    expect(find.textContaining('Tom O. is teaching 4 Yellow'), findsOneWidget);
    await g.up();
    await t.pumpAndSettle();
    expect(slot(maths)['day'], 1, reason: 'refused');
    expect(find.byKey(const ValueKey('drag-hint')), findsNothing);
    // a free place: Thursday 10:20
    g = await t.startGesture(cell(1, 480, 520));
    await g.moveBy(const Offset(10, 10));
    await t.pump();
    await g.moveTo(cell(4, 620, 660));
    await t.pump();
    expect(find.textContaining('Free'), findsOneWidget);
    await g.up();
    await t.pumpAndSettle();
    expect(slot(maths)['day'], 1, reason: 'shown at once, but not sent before Save');
    expect(movesSent(s), isEmpty);
    expect(find.byTooltip('Undo'), findsWidgets, reason: 'there is undo');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(slot(maths)['day'], 4, reason: 'moved');
    expect(movesSent(s), hasLength(1));
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('a published timetable has no moving: the school refuses it, so Edit changes only the sizes and says where lessons are moved', (t) async {
    await startShellTests(t);
    final s = await timetableSchool();
    session.user.put('tt:view${s.id}', 'full');
    await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt)), size: const Size(1400, 900));
    await t.tap(find.byType(ExSwitch));
    await t.pumpAndSettle();
    expect(find.byType(Draggable<TtLesson>), findsNothing);
    expect(find.textContaining('Lessons are moved in a draft'), findsOneWidget);
    final b = load(s);
    final lay = fullLayout(b);
    expect(mv(s, b).why(lesson(b, day: 1, starts: 480, stream: blue), rowOf(lay, 4, blue), col(lay, 620, 660)), contains('Only a draft'));
    await t.pumpWidget(const SizedBox());
  });

  test('the most lessons of a day, where the school set it, is kept for the class and the teacher; a swap counts what leaves', () async {
    final s = await timetableSchool(published: false);
    final b = load(s);
    final lay = fullLayout(b);
    final m = mv(s, b);
    final maths = lesson(b, day: 1, starts: 480, stream: blue);
    final english = lesson(b, day: 3, starts: 580, stream: blue);
    s.db.execute('DELETE FROM settings');
    insertRow(s.db, 'settings', {'id': idOf(200), 'days': 31, 'updated': now0, 'lessons': 3});
    // Blue has the joint double and English on Wednesday: three already
    expect(m.why(maths, rowOf(lay, 3, blue), col(lay, 620, 660)), '4 Blue would have more than 3 lessons on Wednesday.');
    expect(m.why(maths, rowOf(lay, 3, blue), col(lay, 580, 620), onto: english), isNull, reason: 'one leaves as one comes');
    s.db.execute('UPDATE settings SET lessons = NULL, load = 1');
    expect(m.why(maths, rowOf(lay, 4, blue), col(lay, 620, 660)), contains('Tom O. would have more than 1 lessons on Thursday'));
  });
}
