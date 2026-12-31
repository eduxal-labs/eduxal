// A person opens the exam types through the menu, as a person does: Academics, the term, Exams, the plus, the choice of who makes it, the choice of type, and the pages that follow.
import 'dart:ui' show Size;

import 'package:eduxal_school/exams/blend_page.dart';
import 'package:eduxal_school/exams/blend_setup.dart';
import 'package:eduxal_school/exams/supp_setup.dart';
import 'package:flutter/material.dart' show EditableText;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/shell_kit.dart';
import 'exam_school.dart';
import 'kit.dart' show queued;
import 'types_kit.dart';

/// Academics in the menu, the term, and its Exams.
Future<void> _calm(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 400));
  }
}

Future<void> _toExams(WidgetTester t) async {
  // on a wide screen the menu has Exams under Academics; on a phone it is Academics, the term, then its Exams
  if (find.text('Exams').evaluate().isEmpty) {
    await t.tap(find.text('Academics').first);
    await _calm(t);
    if (find.text('Exams').evaluate().isEmpty) {
      await t.tap(find.text('Term 1').first);
      await _calm(t);
    }
  }
  await t.tap(find.text('Exams').first);
  await _calm(t);
}

void main() {
  for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 800))]) {
    shellTest('a person makes a consolidated exam and then a supplementary one through the menu ($label)', (t) async {
      final id = 'e${label.length}' * 12;
      final sync = makeSchool(id, owner: true, me: {'staff'});
      final who = fillExamSchool(sync.db);
      final db = sync.db;
      writtenExam(db, 'Opener', {0: {'maths': 8000}, 1: {'maths': 5000}}, who, starts: 10);
      writtenExam(db, 'Mid term', {0: {'maths': 7000}, 1: {'maths': 6000}}, who, starts: 20);
      writtenExam(db, 'End term', {0: {'maths': 7500}, 1: {'maths': 5000}, 3: {'maths': 2500}}, who, starts: 30);
      await pumpShell(t, id, size: size);
      await _toExams(t);
      expect(find.text('Opener'), findsWidgets);
      expect(find.textContaining('Written test'), findsWidgets, reason: 'the list says what type each exam is');
      await t.tap(find.byTooltip('New exam').first);
      await t.pumpAndSettle();
      await t.tap(find.text('The app makes it'));
      await t.pumpAndSettle();
      await t.tap(find.text('Consolidated exam'));
      await t.pumpAndSettle();
      expect(find.byType(BlendSetupPage), findsOneWidget);
      await t.enterText(find.byType(EditableText).first, 'Term 1 result');
      for (final n in ['Opener', 'Mid term', 'End term']) {
        await t.ensureVisible(find.text(n).first);
        await t.tap(find.text(n).first);
        await t.pump();
      }
      await t.ensureVisible(find.text('Create'));
      await t.tap(find.text('Create'));
      await t.pumpAndSettle();
      expect(queued(db).map((q) => q.$1), ['exam_work.start', 'exam_work.sources']);
      expect(find.byType(BlendExamPage), findsOneWidget);
      expect(find.text('Term 1 result'), findsWidgets);
      await snap(t, 'menu-consolidated-$label');
      // back to the list, and a supplementary exam for the end term
      await systemBack(t);
      await t.pump(const Duration(seconds: 6));
      // wherever Back left the person, the way back to the list of exams is the menu again
      if (find.byTooltip('New exam').evaluate().isEmpty) await _toExams(t);
      expect(find.byTooltip('New exam'), findsWidgets);
      expect(find.text('Term 1 result'), findsWidgets);
      expect(find.textContaining('Consolidated exam'), findsWidgets);
      await t.tap(find.byTooltip('New exam').first);
      await t.pumpAndSettle();
      await t.tap(find.text('I keep the results'));
      await t.pumpAndSettle();
      await t.tap(find.text('Supplementary exam'));
      await t.pumpAndSettle();
      expect(find.byType(SuppSetupPage), findsOneWidget);
      expect(find.text('New supplementary exam'), findsOneWidget);
    });
  }
}
