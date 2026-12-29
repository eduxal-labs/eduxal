// Tests for the 'National style' student ID face. Set ID_SHOTS_DIR to also write PNGs of the
// faces (front and back, 340 and 1000 px wide) for a designer's look; nothing is written otherwise.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:eduxal_school/screens/student_id_national.dart';

Uint8List _portrait() {
  final im = img.Image(width: 300, height: 400);
  for (var y = 0; y < 400; y++) {
    for (var x = 0; x < 300; x++) {
      im.setPixelRgb(x, y, 150 + (y ~/ 8), 180 + (y ~/ 12), 210);
    }
  }
  img.fillCircle(im, x: 150, y: 150, radius: 62, color: img.ColorRgb8(176, 120, 86));
  img.fillRect(im, x1: 118, y1: 195, x2: 182, y2: 250, color: img.ColorRgb8(176, 120, 86));
  img.fillCircle(im, x: 150, y: 400, radius: 150, color: img.ColorRgb8(40, 60, 120));
  img.fillCircle(im, x: 150, y: 110, radius: 66, color: img.ColorRgb8(30, 24, 22), mask: null);
  img.fillCircle(im, x: 150, y: 146, radius: 56, color: img.ColorRgb8(176, 120, 86));
  return Uint8List.fromList(img.encodePng(im));
}

NationalIdData _data({
  String name = 'Wanjiru Achieng Mwangi',
  bool photo = true,
  bool all = true,
  int colours = 0,
  String school = 'Kijani Hill Secondary School',
}) {
  const sets = [
    [Color(0xFF1F3A8A), Color(0xFFF2B705), Color(0xFFB91C1C)],
    [Color(0xFF0B6E4F), Color(0xFF111827), Color(0xFFC8102E)],
    [Color(0xFFFFD60A), Color(0xFFFFE680), Color(0xFFFFF1B0)], // pale: worst case for contrast
  ];
  final c = sets[colours];
  return NationalIdData(
    schoolName: school,
    motto: all ? 'Knowledge, Character, Service' : null,
    contact: all ? 'Tel 0712 345 678 · office@kijanihill.example' : null,
    address: all ? 'P.O. Box 120-00100, Nairobi' : null,
    studentName: name,
    photo: photo ? MemoryImage(_portrait()) : null,
    admissionNo: '2026/0412',
    className: all ? 'Form 3 East' : null,
    sex: all ? 'Female' : null,
    dateOfBirth: all ? '14 MAR 2010' : null,
    house: all ? 'Kilimanjaro' : null,
    residence: all ? 'Boarding' : null,
    issued: all ? '05 JAN 2026' : null,
    validUntil: all ? '30 NOV 2027' : null,
    primary: c[0],
    secondary: c[1],
    tertiary: c[2],
    qr: all ? const NationalIdQr('https://example.org/s/2026-0412') : null,
  );
}

Future<void> _fonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ?? '/tmp/claude-0/sdk/flutter';
  final dir = Directory('$root/bin/cache/artifacts/material_fonts');
  if (!dir.existsSync()) return; // plain run elsewhere: tests still hold with the stand-in font
  final l = FontLoader('Roboto');
  for (final n in ['Regular', 'Medium', 'Bold', 'Black', 'Italic']) {
    final f = File('${dir.path}/Roboto-$n.ttf');
    if (f.existsSync()) l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
  }
  await l.load();
}

Future<void> _pump(WidgetTester t, NationalIdData d, {bool back = false, double width = 340, double? height}) async {
  final h = height ?? width / kIdRatio;
  t.view.physicalSize = Size(width + 40, h + 40);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    home: Material(
      color: const Color(0xFFE9E7E1),
      child: Center(
        child: RepaintBoundary(
          key: const Key('shot'),
          child: SizedBox(width: width, height: height, child: NationalIdCard(data: d, back: back)),
        ),
      ),
    ),
  ));
  if (d.photo != null) {
    await t.runAsync(() async {
      await precacheImage(d.photo!, t.element(find.byType(NationalIdCard)));
    });
    await t.pump();
  }
}

Future<void> _shot(WidgetTester t, String name, double scale) async {
  final dir = Platform.environment['ID_SHOTS_DIR'];
  if (dir == null) return;
  await t.runAsync(() async {
    final b = t.renderObject(find.byKey(const Key('shot'))) as RenderRepaintBoundary;
    final image = await b.toImage(pixelRatio: scale);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    Directory(dir).createSync(recursive: true);
    File('$dir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

String _allText(WidgetTester t) =>
    t.widgetList<Text>(find.byType(Text)).map((e) => e.data ?? e.textSpan?.toPlainText() ?? '').join('\n').toLowerCase();

void main() {
  setUpAll(_fonts);

  testWidgets('the face keeps ID-1 ratio at any size the page offers', (t) async {
    for (final size in [const Size(340, 0), const Size(1000, 0), const Size(300, 80), const Size(500, 900)]) {
      await _pump(t, _data(), width: size.width, height: size.height == 0 ? null : size.height);
      final r = t.getSize(find.byType(FittedBox).first);
      expect(r.width / r.height, closeTo(kIdRatio, 1e-9), reason: '$size');
      expect(kIdRatio, closeTo(85.60 / 53.98, 1e-12));
      expect(t.takeException(), isNull);
    }
    // the fixed canvas it is laid out on has the same ratio
    await _pump(t, _data());
    final canvas = t.widgetList<SizedBox>(find.byType(SizedBox)).firstWhere((s) => s.width == 856.0);
    expect(canvas.width! / canvas.height!, closeTo(kIdRatio, 1e-9));
  });

  testWidgets('ratio holds with large system text', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 2.5;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await _pump(t, _data(name: 'Wanjiru Achieng Mwangi'), width: 340);
    final r = t.getSize(find.byType(FittedBox).first);
    expect(r.width / r.height, closeTo(kIdRatio, 1e-9));
    expect(t.takeException(), isNull);
  });

  testWidgets('no overflow: both sides, with and without photo, long names, three colour sets', (t) async {
    final long = 'Maximilian Oluwaseun Wanjiku-Kamau Nyambura Chebet Ochieng-Odhiambo Muthoni';
    final cases = <(String, NationalIdData)>[
      ('photo', _data()),
      ('nophoto', _data(photo: false, colours: 1)),
      ('long', _data(name: long, colours: 2, school: 'The Kijani Hill Boys and Girls Mixed Day and Boarding Secondary School of Nairobi')),
      ('bare', _data(photo: false, all: false)),
      ('longword', _data(name: 'Abcdefghijklmnopqrstuvwxyzabcdefghijklmnop Mwangi')),
    ];
    for (final c in cases) {
      for (final back in [false, true]) {
        for (final w in [340.0, 1000.0]) {
          await _pump(t, c.$2, back: back, width: w);
          expect(t.takeException(), isNull, reason: '${c.$1} back=$back w=$w');
          await _shot(t, '${c.$1}_${back ? 'back' : 'front'}_${w.toInt()}', w == 340 ? 2 : 1);
        }
      }
    }
  });

  testWidgets('rows without data are left out and nothing is invented', (t) async {
    await _pump(t, _data(all: false, photo: false));
    var s = _allText(t);
    for (final gone in ['date of birth', 'sex', 'class', 'house', 'boarding', 'date of issue', 'valid until']) {
      expect(s.contains(gone), isFalse, reason: gone);
    }
    expect(s, contains('full names'));
    expect(s, contains('2026/0412'));
    await _pump(t, _data(all: false, photo: false), back: true);
    s = _allText(t);
    expect(s.contains('date of birth'), isFalse);
    expect(s.contains('valid until'), isFalse);
    expect(s, contains('if found, return to'));
    expect(s, contains('conditions of use'));
    await _pump(t, _data());
    s = _allText(t);
    for (final here in ['full names', 'date of birth', 'sex', 'class', 'house', 'boarding / day', 'date of issue', 'valid until']) {
      expect(s, contains(here));
    }
  });

  testWidgets('both sides say STUDENT IDENTITY CARD, and no government marks appear', (t) async {
    for (final back in [false, true]) {
      await _pump(t, _data(), back: back);
      expect(find.text('STUDENT IDENTITY CARD'), findsOneWidget);
      final s = _allText(t).replaceAll('not a government document', '');
      for (final bad in [
        'republic', 'jamhuri', 'kenya', 'coat of arms', 'national id', 'serial', 'fingerprint', 'hologram', 'government', '<<<',
      ]) {
        expect(s.contains(bad), isFalse, reason: '$bad back=$back');
      }
    }
  });

  testWidgets('initials stand in for a missing logo', (t) async {
    await _pump(t, _data(photo: false));
    expect(find.text('KHS'), findsOneWidget);
  });
}
