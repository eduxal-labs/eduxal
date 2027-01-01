// Edit with Save, Cancel and Undo: while Edit is on nothing is kept or sent; each drag or move is a step; Save keeps the sizes and sends the moves
// together; leaving with unsaved changes asks; a move is judged with the unsaved moves before it; what no longer fits at Save is said and kept.
import 'dart:async';
import 'dart:convert';
import 'dart:ui' show PointerDeviceKind;

import 'package:eduxal_core/eduxal_core.dart' show ExDialog, ExSwitch;
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/proto/actions.pb.dart' show SlotsMove;
import 'package:eduxal_school/screens/school_timetable.dart';
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/timetable/tt_arrange.dart';
import 'package:eduxal_school/timetable/tt_data.dart';
import 'package:eduxal_school/timetable/tt_grid.dart';
import 'package:eduxal_school/timetable/tt_views.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey, SystemMouseCursors;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/grants.dart';
import 'support/harness.dart';
import 'support/shell_kit.dart' show startShellTests;
import 'support/tt_school.dart';

List<SlotsMove> movesSent(dynamic s) => [
  for (final r in s.db.select('SELECT "values" FROM changes ORDER BY rowid'))
    if (jsonDecode(r['values'] as String) case {'resource': 'slots', 'name': 'move', 'args': final String a}) SlotsMove.fromBuffer(base64.decode(a)),
];

TtBook load(dynamic s) => TtBook.load(s.db, hexOf(Ids.tt), weekdays: [1, 2, 3, 4, 5]);

TtLesson lesson(TtBook b, {required int day, required int starts, required String stream}) => b.lessons.firstWhere((l) => l.day == day && l.starts == starts && l.streams.contains(stream) && !l.isJoint);

final blue = hexOf(Ids.blue);

Finder grips() => find.byWidgetPredicate((w) => w is MouseRegion && w.cursor == SystemMouseCursors.resizeColumn);

Future<dynamic> _open(WidgetTester t, {bool classes = false, Size size = const Size(1400, 900), bool published = false}) async {
  await startShellTests(t);
  final s0 = await timetableSchool(published: published, owner: false);
  final s = holding(s0, [('slots', 'view', null), ('slots', 'drafts', null), ('timetables', 'drafts', null), ('slots', 'move', null)]);
  session.user.put('tt:view${s.id}', classes ? 'classes' : 'full');
  session.user.put('tt:class${s.id}', null);
  saveArrange(s.id, 'full', TtArrange.auto);
  saveArrange(s.id, 'classes', TtArrange.auto);
  await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt), stream: classes ? blue : null), size: size);
  await t.tap(find.byType(ExSwitch));
  await t.pumpAndSettle();
  return s;
}

Future<void> _end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 10));
}

/// Drags the first line of the times wider, by a mouse or a finger.
Future<void> _widen(WidgetTester t, {PointerDeviceKind kind = PointerDeviceKind.touch, double by = 40}) async {
  final g = await t.startGesture(t.getCenter(grips().first), kind: kind);
  await g.moveBy(Offset(by / 2, 0));
  await g.moveBy(Offset(by / 2, 0));
  await g.up();
  await t.pumpAndSettle();
}

void main() {
  for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
    testWidgets('$kind: a drag of a line is one step; Undo, Redo and the keys walk them; nothing is kept until Save', (t) async {
      final s = await _open(t);
      expect(find.byKey(const ValueKey('edit-bar')), findsOneWidget);
      expect(t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save')).onPressed, isNull, reason: 'nothing to save yet');
      double x() => t.getCenter(find.byKey(const ValueKey('lesson-number')).at(1)).dx;
      final x0 = x();
      await _widen(t, kind: kind);
      final x1 = x();
      expect(x1, greaterThan(x0 + 10));
      await _widen(t, kind: kind);
      final x2 = x();
      expect(x2, greaterThan(x1 + 10));
      expect(loadArrange(s.id, 'full').isAuto, isTrue, reason: 'not kept');
      expect(find.textContaining('Sizes changed'), findsOneWidget);
      // one Undo takes back ONE drag
      await t.tap(find.byTooltip('Undo'));
      await t.pumpAndSettle();
      expect(x(), moreOrLessEquals(x1, epsilon: 1));
      await t.tap(find.byTooltip('Redo'));
      await t.pumpAndSettle();
      expect(x(), moreOrLessEquals(x2, epsilon: 1));
      // the keys
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.keyZ);
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await t.pumpAndSettle();
      expect(x(), moreOrLessEquals(x1, epsilon: 1));
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.keyY);
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await t.pumpAndSettle();
      expect(x(), moreOrLessEquals(x2, epsilon: 1));
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.keyZ);
      await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await t.pumpAndSettle();
      expect(x(), moreOrLessEquals(x2, epsilon: 1), reason: 'Ctrl+Shift+Z redoes, and there is nothing more to redo');
      await t.tap(find.byTooltip('Undo'));
      await t.tap(find.byTooltip('Undo'));
      await t.pumpAndSettle();
      expect(x(), moreOrLessEquals(x0, epsilon: 1));
      expect(t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save')).onPressed, isNull, reason: 'all undone: nothing to save');
      // Fit the window is a step like the others
      await _widen(t, kind: kind);
      await t.tap(find.byTooltip('Fit the window'));
      await t.pumpAndSettle();
      expect(x(), moreOrLessEquals(x0, epsilon: 1));
      await t.tap(find.byTooltip('Undo'));
      await t.pumpAndSettle();
      expect(x(), greaterThan(x0 + 10), reason: 'Undo brings the widened sizes back');
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(loadArrange(s.id, 'full').cols, isNotEmpty, reason: 'Save keeps the sizes');
      expect(find.text('Saved.'), findsOneWidget);
      // the message has Undo for a moment: it puts the old sizes back
      await t.tap(find.text('Undo'));
      await t.pumpAndSettle();
      expect(loadArrange(s.id, 'full').isAuto, isTrue);
      expect(t.takeException(), isNull);
      await _end(t);
    });
  }

  testWidgets('Cancel puts everything back, and Edit is off', (t) async {
    final s = await _open(t);
    final x0 = t.getCenter(find.byKey(const ValueKey('lesson-number')).at(1)).dx;
    await _widen(t);
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(t.widget<ExSwitch>(find.byType(ExSwitch)).value, isFalse);
    expect(loadArrange(s.id, 'full').isAuto, isTrue);
    await t.tap(find.byType(ExSwitch));
    await t.pumpAndSettle();
    expect(find.byTooltip('Fit the window'), findsNothing, reason: 'all as it was');
    expect(t.getCenter(find.byKey(const ValueKey('lesson-number')).at(1)).dx, moreOrLessEquals(x0, epsilon: 1));
    expect(movesSent(s), isEmpty);
    await _end(t);
  });

  testWidgets('leaving with unsaved changes asks: Stay, Don\'t save, Save (Back, the switch, another view)', (t) async {
    final s = await _open(t);
    await _widen(t);
    // Back
    final nav = Navigator.of(t.element(find.byType(TimetablePage)));
    unawaited(nav.maybePop());
    await t.pumpAndSettle();
    expect(find.text('Keep your changes?'), findsOneWidget);
    await t.tap(find.descendant(of: find.byType(ExDialog), matching: find.text('Stay')));
    await t.pumpAndSettle();
    expect(find.byType(TimetablePage), findsOneWidget);
    expect(t.widget<ExSwitch>(find.byType(ExSwitch)).value, isTrue);
    // turning Edit off
    await t.tap(find.byType(ExSwitch));
    await t.pumpAndSettle();
    expect(find.text('Keep your changes?'), findsOneWidget);
    await t.tap(find.descendant(of: find.byType(ExDialog), matching: find.text("Don't save")));
    await t.pumpAndSettle();
    expect(t.widget<ExSwitch>(find.byType(ExSwitch)).value, isFalse);
    expect(loadArrange(s.id, 'full').isAuto, isTrue, reason: "Don't save keeps nothing");
    // again, and Save
    await t.tap(find.byType(ExSwitch));
    await t.pumpAndSettle();
    await _widen(t);
    await t.tap(find.text('Grades'));
    await t.pumpAndSettle();
    expect(find.text('Keep your changes?'), findsOneWidget, reason: 'another view asks too');
    await t.tap(find.descendant(of: find.byType(ExDialog), matching: find.text('Save')));
    await t.pumpAndSettle();
    expect(loadArrange(s.id, 'full').cols, isNotEmpty);
    expect(find.text('Keep your changes?'), findsNothing);
    await _end(t);
  });

  testWidgets('a moved lesson shows at once, is sent only by Save, and the next move is judged with it', (t) async {
    final s = await _open(t, classes: true);
    final book = load(s);
    final lay = classLayout(book, blue);
    final fit = fitTable(layout: lay, width: t.getSize(find.byType(TtGrid)).width, height: t.getSize(find.byType(TtGrid)).height, textScale: 1);
    final m = fit.m;
    final origin = t.getTopLeft(find.byType(TtGrid));
    Offset cell(int day, int starts, int ends) {
      final ci = lay.cols.indexWhere((c) => c.starts == starts && c.ends == ends);
      final ri = lay.rows.indexWhere((r) => r.day == day);
      return origin + Offset((m.nameW + m.colX[ci] + m.colW[ci] / 2) * fit.scale, (m.headH + ri * m.rowH + m.rowH / 2) * fit.scale);
    }

    Future<void> drag(Offset from, Offset to, {bool drop = true}) async {
      final g = await t.startGesture(from, kind: PointerDeviceKind.mouse);
      await g.moveBy(const Offset(10, 10));
      await t.pump();
      await g.moveTo(to);
      await t.pump();
      if (drop) await g.up();
      await t.pumpAndSettle();
    }

    String dayOf(TtLesson l) => '${s.db.first('SELECT day FROM slots WHERE id = ?', [bytesOf(l.slots.first)])!['day']}';
    final maths = lesson(book, day: 1, starts: 480, stream: blue);
    // Monday 08:00 maths (Tom) to Thursday 10:20
    await drag(cell(1, 480, 520), cell(4, 620, 660));
    expect(dayOf(maths), '1', reason: 'not sent');
    expect(movesSent(s), isEmpty);
    expect(find.textContaining('1 lesson moved'), findsOneWidget);
    // Monday 08:00 is free now, only because of the unsaved move: English of Wednesday may go there
    final eng = lesson(book, day: 3, starts: 580, stream: blue);
    await drag(cell(3, 580, 620), cell(1, 480, 520), drop: false);
    expect(find.textContaining('Free'), findsOneWidget, reason: 'judged with the unsaved move before it');
    final up = await t.startGesture(cell(1, 480, 520), kind: PointerDeviceKind.mouse);
    await up.up();
    await t.pumpAndSettle();
    expect(dayOf(eng), '3');
    // Undo takes the move back; the place is free again
    await t.tap(find.byTooltip('Undo'));
    await t.pumpAndSettle();
    expect(find.textContaining('1 lesson moved'), findsNothing);
    await drag(cell(1, 480, 520), cell(4, 620, 660));
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(dayOf(maths), '4');
    expect(movesSent(s), hasLength(1), reason: 'the moves are sent together, one action for each');
    await _end(t);
  });

  testWidgets('somebody else changed the timetable meanwhile: Save says what no longer fits, sends the rest and keeps that one to decide on', (t) async {
    final s = await _open(t, classes: true);
    final book = load(s);
    final lay = classLayout(book, blue);
    final fit = fitTable(layout: lay, width: t.getSize(find.byType(TtGrid)).width, height: t.getSize(find.byType(TtGrid)).height, textScale: 1);
    final m = fit.m;
    final origin = t.getTopLeft(find.byType(TtGrid));
    Offset cell(int day, int starts, int ends) {
      final ci = lay.cols.indexWhere((c) => c.starts == starts && c.ends == ends);
      final ri = lay.rows.indexWhere((r) => r.day == day);
      return origin + Offset((m.nameW + m.colX[ci] + m.colW[ci] / 2) * fit.scale, (m.headH + ri * m.rowH + m.rowH / 2) * fit.scale);
    }

    final g = await t.startGesture(cell(1, 480, 520), kind: PointerDeviceKind.mouse);
    await g.moveBy(const Offset(10, 10));
    await t.pump();
    await g.moveTo(cell(4, 620, 660));
    await t.pump();
    await g.up();
    await t.pumpAndSettle();
    expect(find.textContaining('1 lesson moved'), findsOneWidget);
    // meanwhile the school puts Blue's own lesson at Thursday 10:20 (another device): take the English of Wednesday there
    final eng = lesson(book, day: 3, starts: 580, stream: blue);
    final thu = book.periodsOf(blue, 4).firstWhere((p) => p.starts == 620 && p.kind == 0);
    s.db.execute('UPDATE slots SET day = 4, period = ? WHERE id = ?', [bytesOf(thu.id), bytesOf(eng.slots.first)]);
    await t.pumpAndSettle();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.textContaining('no longer fits'), findsOneWidget);
    expect(find.textContaining('already has'), findsOneWidget, reason: 'the reason is said');
    expect(movesSent(s), isEmpty, reason: 'what does not fit is not sent');
    expect(t.widget<ExSwitch>(find.byType(ExSwitch)).value, isTrue, reason: 'kept to decide on');
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    await _end(t);
  });
}
