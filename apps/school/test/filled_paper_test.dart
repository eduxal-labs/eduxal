import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/content.dart';
import 'package:eduxal_school/content/demo_content.dart';
import 'package:eduxal_school/content/paper_pdf.dart';
import 'package:eduxal_school/content/store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:zxing2/qrcode.dart';

class _Store extends ContentStore {
  _Store() : super('s');
  @override
  Future<Uint8List?> media(String lesson, String media) async => demoMedia(media);
}

/// Every QR code found on a page picture: the picture is cut into overlapping windows, since a reader finds one code at a time.
Set<String> _codes(img.Image page) {
  final out = <String>{};
  const win = 330;
  for (var y = 0; y < page.height; y += win ~/ 2) {
    for (var x = 0; x < page.width; x += win ~/ 2) {
      final w = img.copyCrop(page, x: x, y: y, width: win.clamp(0, page.width - x), height: win.clamp(0, page.height - y));
      if (w.width < 100 || w.height < 100) continue;
      final px = Int32List.fromList([
        for (var j = 0; j < w.height; j++)
          for (var i = 0; i < w.width; i++) (255 << 24) | (w.getPixel(i, j).r.toInt() << 16) | (w.getPixel(i, j).g.toInt() << 8) | w.getPixel(i, j).b.toInt(),
      ]);
      try {
        final bitmap = BinaryBitmap(HybridBinarizer(RGBLuminanceSource(w.width, w.height, px)));
        out.add(QRCodeReader().decode(bitmap).text);
      } catch (_) {}
    }
  }
  return out;
}

Future<img.Image> _raster(Uint8List pdf, String name) async {
  final dir = Directory.systemTemp.createTempSync('filled');
  File('${dir.path}/$name.pdf').writeAsBytesSync(pdf);
  final r = await Process.run('pdftoppm', ['-r', '200', '-f', '1', '-l', '1', '-png', '${dir.path}/$name.pdf', '${dir.path}/$name']);
  expect(r.exitCode, 0, reason: 'pdftoppm (poppler) turns the PDF into a picture: ${r.stderr}');
  final png = dir.listSync().whereType<File>().firstWhere((f) => f.path.endsWith('.png'));
  return img.decodePng(png.readAsBytesSync())!;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('long handwriting is made smaller, then cut, to stay inside its space', () {
    const w = 170.0 * 2.83, h = 24.0 * 2.83; // 170 x 24 mm in points
    final short = handFit('A short answer.', w, h, 14);
    expect(short.shown, 'A short answer.');
    expect(short.size, 14);
    final long = handFit('word ' * 120, w, h, 14);
    expect(long.size, lessThan(14));
    expect(long.size * 1.2 * (long.shown.length * long.size * 0.4 / w).ceil(), lessThanOrEqualTo(h + long.size));
    final huge = handFit('x' * 5000, w, h, 14);
    expect(huge.shown.endsWith('…'), isTrue);
    expect(huge.shown.length, lessThan(5000));
    expect(huge.size, greaterThanOrEqualTo(6));
  });

  testWidgets('a filled-in paper still has the same QR codes, and shows the writing', (t) async {
    final pair = await t.runAsync(() async {
      await _katex();
      final topic = demoTopic('t');
      final qs = [for (final p in topic.questions.take(3)) PaperQuestion(p.id, p.version, p.lesson, Question.of(demoVersion('questions', p.id)))];
      const student = '6763a1f0a1b2c3d4e5f60b01';
      final info = PaperInfo(school: 'Sunrise Academy', title: 'Fractions', subject: 'Mathematics', item: '6763a1f0a1b2c3d4e5f60aaa');
      final paper = StudentPaper(student: student, name: 'Amina Achieng', number: '2231', klass: '7 Blue', questions: qs);
      final long = 'The common denominator is twelve so I change both fractions and then add the tops. ' * 12;
      final hand = Hand(await handFont(), {for (final q in qs) '$student/${q.id}': [for (final _ in q.q.parts) q == qs.first ? long : 'Three quarters']}, seed: 7);
      final plain = await buildPapers(info, [paper], _Store());
      final filled = await buildPapers(info, [paper], _Store(), hand: hand);
      return (await _raster(plain, 'plain'), await _raster(filled, 'filled'));
    });
    final (plain, filled) = pair!;
    final before = _codes(plain), after = _codes(filled);
    expect(before.length, greaterThanOrEqualTo(2), reason: 'the page code and a question code are found on the plain paper');
    expect(after, before, reason: 'the same codes read on the filled-in paper');
    final out = Platform.environment['PAPER_PNG'];
    if (out != null) File(out).writeAsBytesSync(img.encodePng(filled));
    var different = 0;
    for (var y = 0; y < plain.height; y += 3) {
      for (var x = 0; x < plain.width; x += 3) {
        if ((plain.getPixel(x, y).r - filled.getPixel(x, y).r).abs() > 60) different++;
      }
    }
    expect(different, greaterThan(200), reason: 'handwriting was drawn on the page');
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
