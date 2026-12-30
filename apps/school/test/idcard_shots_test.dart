// A tool for looking at the card designs: draws every design, front and back, with short and long names, with and without photo and
// logo, in several colour sets, onto contact sheets (PNG files). Only runs when IDCARD_SHOTS names a folder to write them to.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:eduxal_school/idcard/idcard_data.dart';
import 'package:eduxal_school/idcard/idcard_faces.dart';
import 'package:eduxal_school/idcard/idcard_pdf.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/idcard_kit.dart';

const _sets = <String, List<Color>>{
  'blue': [Color(0xFF1F4E8C), Color(0xFFF2B705)],
  'green': [Color(0xFF14532D), Color(0xFFFACC15), Color(0xFF0B6E4F)],
  'maroon': [Color(0xFF7A1F2B), Color(0xFFE5E7EB)],
  'dark': [Color(0xFF111827), Color(0xFFF2B705)],
};

void main() {
  final out = Platform.environment['IDCARD_SHOTS'];
  testWidgets('contact sheets of every design', skip: out == null, (t) async {
    await t.runAsync(loadFonts);
    final dir = Directory(out!)..createSync(recursive: true);
    final photo = await t.runAsync(() => samplePicture(w: 400, h: 500));
    final logo = await t.runAsync(
      () => samplePicture(w: 300, h: 300, logo: true),
    );
    const longSchool =
        'St. Augustine of Hippo Memorial Girls Secondary School and Teachers College';
    IdCard short({bool p = true, bool l = true}) => sampleCard(
      photo: p ? photo : null,
      logo: l ? logo : null,
      name: 'Amina Kamau',
      school: 'Sunrise Academy',
      contact: '0712 345 678 · PO Box 12, Nyeri',
    );
    IdCard long({bool p = true, bool l = true}) => sampleCard(
      photo: p ? photo : null,
      logo: l ? logo : null,
      name: 'Wanjiru Muthoni Kamau-Odhiambo Junior',
      school: longSchool,
      klass: 'Form 3 East Science Stream',
      contact:
          'Phone 0712 345 678, 0733 000 111 · PO Box 12-10100, Nyeri, Kenya · office@example.school',
    );
    final rows = <(String, IdCard, String)>[
      ('short, photo, logo, blue', short(), 'blue'),
      ('long, no photo, no logo, blue', long(p: false, l: false), 'blue'),
      ('short, no photo, logo, green', short(p: false), 'green'),
      ('long, photo, logo, maroon', long(), 'maroon'),
      ('short, photo, no logo, dark', short(l: false), 'dark'),
    ];
    const w = 486.0;
    final h = w * idCardHigh / idCardWide;
    Future<ui.Image> decode(Uint8List png) async =>
        (await (await ui.instantiateImageCodec(png)).getNextFrame()).image;
    for (var d = 0; d < idDesigns.length; d++) {
      final faces = <ui.Image>[];
      await t.runAsync(() async {
        for (final r in rows) {
          final set = IdSetting(
            design: d,
            colors: _sets[r.$3]!,
            contact: r.$2.contact,
          );
          for (final side in IdSide.values) {
            faces.add(
              await decode(
                await renderIdFace(r.$2, set, side, design: d, width: w),
              ),
            );
          }
        }
        for (final (name, from, to) in [('a', 0, 3), ('b', 3, 5)]) {
          const pad = 14.0;
          final rec = ui.PictureRecorder();
          final c = Canvas(rec);
          final rowsHere = to - from;
          final total = Size(2 * w + 3 * pad, rowsHere * (h + pad) + pad);
          c.drawRect(
            Offset.zero & total,
            Paint()..color = const Color(0xFFD7DAE0),
          );
          for (var i = 0; i < rowsHere; i++) {
            for (var s = 0; s < 2; s++) {
              c.drawImage(
                faces[(from + i) * 2 + s],
                Offset(pad + s * (w + pad), pad + i * (h + pad)),
                Paint(),
              );
            }
          }
          final img = await rec.endRecording().toImage(
            total.width.round(),
            total.height.round(),
          );
          final png = (await img.toByteData(
            format: ui.ImageByteFormat.png,
          ))!.buffer.asUint8List();
          File('${dir.path}/design$d$name.png').writeAsBytesSync(png);
        }
      });
    }
  });

  testWidgets(
    'the PDF pages of three designs in every layout',
    skip: out == null,
    (t) async {
      await t.runAsync(loadFonts);
      final dir = Directory(out!)..createSync(recursive: true);
      final photo = await t.runAsync(() => samplePicture(w: 400, h: 500));
      final logo = await t.runAsync(
        () => samplePicture(w: 300, h: 300, logo: true),
      );
      final cards = [
        for (var i = 0; i < 9; i++)
          sampleCard(
            photo: i.isEven ? photo : null,
            logo: logo,
            name: i == 3
                ? 'Wanjiru Muthoni Kamau-Odhiambo Junior'
                : 'Student Number ${i + 1}',
            contact: '0712 345 678',
          ),
      ];
      for (final d in [0, 5, 8]) {
        for (final sheet in IdSheet.values) {
          final bytes = await t.runAsync(
            () => idCardPdf(
              cards,
              IdSetting(
                design: d,
                colors: const [Color(0xFF1F4E8C), Color(0xFFF2B705)],
              ),
              design: d,
              sheet: sheet,
            ),
          );
          final f = File('${dir.path}/pdf-d$d-${sheet.name}.pdf')
            ..writeAsBytesSync(bytes!);
          Process.runSync('pdftoppm', [
            '-r',
            '70',
            '-png',
            '-f',
            '1',
            '-l',
            '3',
            f.path,
            '${dir.path}/pdf-d$d-${sheet.name}',
          ]);
        }
      }
    },
  );
}
