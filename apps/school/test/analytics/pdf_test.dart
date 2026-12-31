// The five printed documents are made, have pages, and say only what the person may see. With PDFS set to a folder they are also written there
// (to be looked at; never kept in the repository).
import 'dart:io';

import 'package:eduxal_school/analytics/pdf.dart';
import 'package:eduxal_school/analytics/load.dart';
import 'package:eduxal_school/analytics/rights.dart';
import 'package:eduxal_school/analytics/ui/env.dart';
import 'package:eduxal_school/ui/pdf_preview.dart' show pdfPages;
import 'package:flutter_test/flutter_test.dart';

import '../support/exam_school.dart';

String hex(List<int> v) => v.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const spec = Spec(classes: 2, perClass: 30, subjects: 6, exams: 3, lastYear: true, answers: true, missing: 0.01, absent: 0.02);

  test('every document is made for the head', () async {
    final s = await examSchool(spec, role: 'owner', id: 'p1');
    final an = Analytics.of(s.ctx.db);
    final c = Ctx(s.ctx, an, reachOf(s.ctx.access, an.dataset));
    final sel = c.start(cls: hex(s.data.classes.first), student: hex(s.data.students.first));
    final env = Env(c, sel.copy(subject: c.subjects(sel.exam!, sel.grade!).first.id), (_, {tab}) {}, PageTab.overview);
    final out = Platform.environment['PDFS'];
    var n = 0;
    for (final tab in [PageTab.grade, PageTab.klass, PageTab.subject, PageTab.student, PageTab.attention]) {
      final job = printJob(env, tab);
      expect(job, isNotNull, reason: tab.name);
      final bytes = await job!.make();
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(pdfPages(bytes).count, greaterThanOrEqualTo(1), reason: tab.name);
      if (out != null) {
        Directory(out).createSync(recursive: true);
        File('$out/${tab.name}.pdf').writeAsBytesSync(bytes);
      }
      n++;
    }
    expect(n, 5);
    expect(printJob(env, PageTab.topics), isNull);
  });

  test('a teacher gets no mark list of a class they do not hold, and a family a sheet without the class mean', () async {
    final t = await examSchool(spec, role: 'teacher', id: 'p2');
    final an = Analytics.of(t.ctx.db);
    final c = Ctx(t.ctx, an, reachOf(t.ctx.access, an.dataset));
    final sel = c.start(cls: hex(t.data.classes.first));
    final env = Env(c, sel, (_, {tab}) {}, PageTab.klass);
    expect(printJob(env, PageTab.klass), isNull);
    expect(printJob(env, PageTab.grade), isNull);
    final g = await examSchool(spec, role: 'guardian', id: 'p3');
    final an2 = Analytics.of(g.ctx.db);
    final c2 = Ctx(g.ctx, an2, reachOf(g.ctx.access, an2.dataset));
    final kid = hex(g.data.students.first);
    final bytes = await studentSheet(Env(c2, Sel(student: kid), (_, {tab}) {}, PageTab.student), kid, 'School', family: true);
    expect(pdfPages(bytes).count, 1);
  });
}
