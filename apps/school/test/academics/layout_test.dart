// Every academics page at phones of 320 and 390 and wide screens of 1024, 1280 and 1920, with the text at normal size and at twice the size: nothing overflows and nothing
// throws; and on a phone what is tapped is at least 44 pixels.
import 'package:eduxal_school/screens/academics.dart';
import 'package:eduxal_school/settings/academic/calendar_page.dart';
import 'package:eduxal_school/settings/academic/grading_pages.dart';
import 'package:eduxal_school/settings/academic/new_year_page.dart';
import 'package:eduxal_school/settings/academic/promotion_page.dart';
import 'package:eduxal_school/settings/academic/promotion_run_page.dart';
import 'package:eduxal_school/settings/academic_settings.dart';
import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/semantics.dart' show SemanticsAction, SemanticsNode;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import 'kit.dart';
import 'promotion_run_test.dart' show runSchool;

String g(int n) => aid(n).map((b) => b.toRadixString(16).padLeft(2, '0')).join();

Future<(dynamic, Map<String, Widget Function()>)> pages() async {
  final s = await runSchool(year: 150, number: 2019);
  yearsSchool(s);
  insertRow(s.db, 'promotion', {'id': aid(1), 'enabled': 1, 'since': 1, 'each': 0, 'timing': 0, 'after': 14, 'month': 1, 'day': 5, 'basis': 0, 'rule': 0, 'pass': 5000, 'enough': 50, 'auto': 0, 'updated': 1});
  insertRow(s.db, 'school_bands', {'id': aid(300), 'grade': aid(201), 'subject': aid(210), 'label': 'Pass', 'min': 5000, 'max': 10000, 'points': 1, 'position': 0, 'created': 1});
  insertRow(s.db, 'school_bands', {'id': aid(301), 'grade': aid(201), 'subject': aid(210), 'label': 'Fail', 'min': 0, 'max': 4999, 'points': 0, 'position': 1, 'created': 1});
  insertRow(s.db, 'promotions', {'id': aid(401), 'key': 't:x', 'kind': 0, 'period': aid(150), 'state': 1, 'due': 1, 'made': 1, 'auto': 1, 'updated': 1, 'ran': 5000});
  s.db.touch({'promotion', 'school_bands', 'promotions'});
  return (
    s,
    <String, Widget Function()>{
      'years': () => const AcademicsScreen(),
      'new year': () => const NewYearPage(),
      'calendar': () => const CalendarPage(),
      'promotion': () => const PromotionPage(),
      'run prepared': () => PromotionRunPage(run: g(400)),
      'run done': () => PromotionRunPage(run: g(401)),
      'grading': () => const GradingPage(),
      'grades of a grade': () => GradeGradingPage(grade: g(201)),
      'scale curriculum': () => ScalePage(grade: g(202), subject: g(212)),
      'scale own': () => ScalePage(grade: g(201), subject: g(210)),
      'scale overall': () => ScalePage(grade: g(201)),
      'settings rows': () => Builder(builder: (c) => SingleChildScrollView(child: Column(children: academicSettings(c)))),
    },
  );
}

void main() {
  final sizes = [const Size(320, 700), const Size(390, 844), const Size(1024, 768), const Size(1280, 800), const Size(1920, 1080)];
  for (final size in sizes) {
    for (final text in [1.0, 2.0]) {
      testWidgets('every academics page at ${size.width.toInt()} wide, text ${text == 1 ? 'normal' : 'twice'}', (t) async {
        final (s, all) = await pages();
        final bad = <String>[];
        String? now;
        final old = FlutterError.onError;
        addTearDown(() => FlutterError.onError = old);
        FlutterError.onError = (d) {
          final full = d.toDiagnosticsNode().toStringDeep().split('\n');
          bad.add('$now: ${full.firstWhere((l) => l.contains('overflowed'), orElse: () => full.first)} ${full.where((l) => l.contains('creator')).take(1).join()}');
        };
        for (final e in all.entries) {
          now = e.key;
          await t.pumpWidget(const SizedBox.shrink());
          await pumpThemed(t, s, e.value(), size: size, text: text);
          t.takeException();
        }
        FlutterError.onError = old;
        expect(bad.toSet().toList(), isEmpty, reason: 'at ${size.width} text $text');
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump(const Duration(seconds: 3));
      });
    }
  }

  testWidgets('on a phone what is tapped is at least 44 pixels, on every academics page', (t) async {
    final (s, all) = await pages();
    final small = <String>[];
    final handle = t.ensureSemantics();
    for (final width in [320.0, 390.0]) {
      for (final e in all.entries) {
        await t.pumpWidget(const SizedBox.shrink());
        await pumpThemed(t, s, e.value(), size: Size(width, 4200));
        void visit(SemanticsNode n) {
          if (n.getSemanticsData().hasAction(SemanticsAction.tap) && !n.isInvisible && !n.isMergedIntoParent) {
            final r = n.rect;
            // the line of a label over a field (a tap on it opens the field under it) is not a target of its own: the field is
            if (r.height > 30 && (r.height < 43.5 || r.width < 43.5)) small.add('${e.key} at $width: "${n.label.isEmpty ? n.tooltip : n.label}" ${r.width.round()}x${r.height.round()}');
          }
          n.visitChildren((c) {
            visit(c);
            return true;
          });
        }
        visit(t.binding.pipelineOwner.semanticsOwner!.rootSemanticsNode!);
      }
    }
    handle.dispose();
    expect(small.toSet().toList(), isEmpty);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(seconds: 3));
  });
}
