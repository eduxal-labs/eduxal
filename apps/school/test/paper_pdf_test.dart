import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_school/content/demo_content.dart';
import 'package:eduxal_core/content.dart';
import 'package:eduxal_school/content/paper_pdf.dart';
import 'package:eduxal_school/content/store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Serves the demo lesson's media without a session.
class _Store extends ContentStore {
  _Store() : super('s');
  @override
  Future<Uint8List?> media(String lesson, String media) async => demoMedia(media);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('QR payloads follow the agreed layout', () {
    final page = pageCode('6763a1f0a1b2c3d4e5f60001', '6763a1f0a1b2c3d4e5f60002', 3, pages: 4, questions: 9, marks: 300);
    expect(page.length, 30);
    expect(page.first, 3);
    expect(pageCode('6763a1f0a1b2c3d4e5f60001', '6763a1f0a1b2c3d4e5f60002', 1, pages: 1, questions: 1, marks: 1, layout: layoutCompact).first, 4);
    expect(page.sublist(25), [3, 4, 9, 1, 44]);
    final q = questionCode('6763a1f0a1b2c3d4e5f60003', '6763a1f0a1b2c3d4e5f60004');
    expect(q.length, 25);
    expect(q.sublist(1, 13), [0x67, 0x63, 0xa1, 0xf0, 0xa1, 0xb2, 0xc3, 0xd4, 0xe5, 0xf6, 0x00, 0x03]);
  });

  testWidgets('papers print every answer space with QR codes', (t) async {
    final bytes = await t.runAsync(() async {
      await _katex();
      final topic = demoTopic('t');
      final qs = [for (final p in topic.questions) PaperQuestion(p.id, p.version, p.lesson, Question.of(demoVersion('questions', p.id)))];
      return buildPapers(
        PaperInfo(school: 'Sunrise Academy', title: 'Fractions · Redo 1', subject: 'Mathematics', item: '6763a1f0a1b2c3d4e5f60aaa', due: 'Friday 25 December'),
        [
          StudentPaper(student: '6763a1f0a1b2c3d4e5f60b01', name: 'Amina Achieng', number: '2231', klass: '7 Blue', questions: qs),
          StudentPaper(student: '6763a1f0a1b2c3d4e5f60b02', name: 'Brian Mwangi', number: '2301', klass: '7 Blue', questions: qs.reversed.toList()),
        ],
        _Store(),
      );
    });
    expect(bytes, isNotNull);
    expect(String.fromCharCodes(bytes!.sublist(0, 5)), '%PDF-');
    final out = Platform.environment['PAPER_OUT'];
    if (out != null) File(out).writeAsBytesSync(bytes);
  });
}

// The maths fonts, so formulas render as on a device (tests use a block font otherwise).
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
