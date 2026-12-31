// Both kinds of paper as real PDFs: with answer spaces (page code at the top, question codes at the right) and compact (questions only,
// codes in front). With PAPERS_DIR set the PDFs and a manifest of what each page must say are written there, for the school's own reader to
// read (services school/test/printed.mjs).
import 'dart:convert';
import 'dart:io';

import 'package:eduxal_core/content.dart';
import 'package:eduxal_school/content/demo_content.dart';
import 'package:eduxal_school/content/paper_pdf.dart';
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/testing/accuracy.dart' show dropLastPage;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _Store extends ContentStore {
  _Store() : super('s');
  @override
  Future<Uint8List?> media(String lesson, String media) async => demoMedia(media);
}

int pagesOf(Uint8List pdf) => RegExp(r'/Type/Page\b').allMatches(String.fromCharCodes(pdf)).length;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const item = '6763a1f0a1b2c3d4e5f60aaa';
  final students = [('6763a1f0a1b2c3d4e5f60b01', 'Amina Achieng', '2231'), ('6763a1f0a1b2c3d4e5f60b02', 'Brian Mwangi', '2301')];

  testWidgets('both kinds are made, the compact one on far fewer pages', (t) async {
    await t.runAsync(() async {
      await _katex();
      final qs = [for (final p in demoTopic('t').questions) PaperQuestion(p.id, p.version, p.lesson, Question.of(demoVersion('questions', p.id)))];
      StudentPaper paper((String, String, String) s, {bool reverse = false}) => StudentPaper(student: s.$1, name: s.$2, number: s.$3, klass: '7 Blue', questions: reverse ? [for (final (i, q) in qs.reversed.indexed) i == 0 ? PaperQuestion(q.id, '6763a1f0a1b2c3d4e5f60c02', q.lesson, q.q) : q] : qs);
      final info = PaperInfo(school: 'Sunrise Academy', title: 'Fractions · Redo 1', subject: 'Mathematics', item: item, due: 'Friday 25 December');
      final out = Platform.environment['PAPERS_DIR'];
      final manifest = <Map<String, Object?>>[];
      for (final space in [true, false]) {
        final all = await buildPapers(info, [paper(students[0]), paper(students[1], reverse: true)], _Store(), space: space);
        expect(String.fromCharCodes(all.sublist(0, 5)), '%PDF-');
        final entry = {'file': space ? 'spaces.pdf' : 'compact.pdf', 'layout': space ? 3 : 4, 'item': item, 'students': <Map<String, Object?>>[]};
        for (final (i, s) in students.indexed) {
          final one = paper(s, reverse: i == 1);
          final pages = pagesOf(await buildPapers(info, [one], _Store(), space: space));
          (entry['students']! as List).add({'student': s.$1, 'pages': pages, 'questions': [for (final q in one.questions) '${q.id}/${q.version}']});
        }
        manifest.add(entry);
        final total = (entry['students']! as List).fold<int>(0, (a, s) => a + ((s as Map)['pages'] as int));
        // the second student's first question is the same question at another VERSION: its code names that version, and marking follows it
        expect((entry['students']! as List).map((x) => ((x as Map)['questions'] as List).first).toSet().length, 2);
        expect(pagesOf(all), total, reason: 'each student starts on a page of their own');
        if (out != null) File('$out/${entry['file']}').writeAsBytesSync(all);
      }
      final pagesSpaces = ((manifest[0]['students']! as List).first as Map)['pages'] as int;
      final pagesCompact = ((manifest[1]['students']! as List).first as Map)['pages'] as int;
      expect(pagesCompact, lessThan(pagesSpaces), reason: 'compact: $pagesCompact pages, with spaces: $pagesSpaces');
      expect(pagesCompact, 1, reason: 'the demo questions fit one compact page');
      if (out != null) File('$out/manifest.json').writeAsStringSync(jsonEncode(manifest));
    });
  });

  testWidgets('a paper handed in with its last page left out has one page fewer and nothing else changed', (t) async {
    await t.runAsync(() async {
      final qs = [for (final p in demoTopic('t').questions) PaperQuestion(p.id, p.version, p.lesson, Question.of(demoVersion('questions', p.id)))];
      final pdf = await buildPapers(PaperInfo(school: 'S', title: 'T', subject: 'M', item: item), [StudentPaper(student: students[0].$1, name: 'A', number: '1', klass: '7', questions: qs)], _Store());
      final text = String.fromCharCodes(pdf), count = int.parse(RegExp(r'/Count (\d+)').firstMatch(text)!.group(1)!);
      final less = dropLastPage(pdf), after = String.fromCharCodes(less);
      expect(count, greaterThan(1));
      expect(less.length, pdf.length);
      expect(RegExp(r'/Count (\d+)').firstMatch(after)!.group(1), '${count - 1}');
      expect(RegExp(r'\d+ 0 R').allMatches(RegExp(r'/Kids\[([^\]]*)\]').firstMatch(after)!.group(1)!).length, count - 1);
    });
  });

  test('page codes carry the layout, and papers printed before are not changed', () {
    final a = pageCode(students[0].$1, item, 2, pages: 3, questions: 9, marks: 20);
    expect(a.first, layoutSpaces);
    expect(pageCode(students[0].$1, item, 1, pages: 1, questions: 1, marks: 1, layout: layoutCompact).first, layoutCompact);
    expect(a.sublist(1), pageCode(students[0].$1, item, 2, pages: 3, questions: 9, marks: 20, layout: 2).sublist(1), reason: 'only the layout number differs');
  });
}

Future<void> _katex() async {
  const dir = 'packages/flutter_math_fork/lib/katex_fonts/fonts';
  final families = <String, List<String>>{};
  for (final f in ['Main-Regular', 'Main-Italic', 'Main-Bold', 'Main-BoldItalic', 'Math-Italic', 'Math-BoldItalic', 'AMS-Regular', 'Size1-Regular', 'Size2-Regular', 'Size3-Regular', 'Size4-Regular', 'Caligraphic-Regular', 'SansSerif-Regular', 'Script-Regular', 'Typewriter-Regular', 'Fraktur-Regular']) {
    families.putIfAbsent('KaTeX_${f.split('-').first}', () => []).add('$dir/KaTeX_$f.ttf');
  }
  for (final e in families.entries) {
    final l = FontLoader('packages/flutter_math_fork/${e.key}');
    for (final a in e.value) {
      l.addFont(rootBundle.load(a));
    }
    await l.load();
  }
}
