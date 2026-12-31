// Pictures of the printed sheets (class, teacher, subject, poster; A4 and A3; plain and colour) for schools of different sizes: only when SHOTS names a
// folder (SHOTS=/some/folder flutter test test/timetable_sheets_shots_test.dart). They are not kept in the repository.
import 'dart:io';

import 'package:eduxal_school/timetable/tt_data.dart';
import 'package:eduxal_school/timetable/tt_pdf.dart';
import 'package:eduxal_school/timetable/tt_views.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';

import 'support/synth_tt.dart';

void main() {
  final out = Platform.environment['SHOTS'];
  if (out == null) {
    test('pictures are only made when SHOTS is set', () {}, skip: true);
    return;
  }
  final cases = <(String, SynthTt)>[
    ('s2', synthBook(classes: 2, perGrade: 2, lessons: 8)),
    ('s12', synthBook(classes: 12, perGrade: 4, lessons: 8)),
    ('s12long12', synthBook(classes: 12, perGrade: 4, lessons: 12, long: true)),
    ('s30', synthBook(classes: 30, perGrade: 5, lessons: 8)),
    ('s30l12', synthBook(classes: 30, perGrade: 6, lessons: 12, long: true, days: 6)),
  ];
  testWidgets('upright', (t) async {
    final s = synthBook(classes: 12, perGrade: 4, lessons: 8);
    final b = s.book;
    final secs = [...sectionsToPrint(b, kind: TtViewKind.classes, stream: s.streams[3]), ...sectionsToPrint(b, kind: TtViewKind.full, poster: true, day: 2)];
    final bytes = await t.runAsync(() => timetablePdf(b, school: 'Eduxal Demo School', sections: secs, colour: true, landscape: false, printed: DateTime(2026, 12, 31)));
    File('$out/up.pdf').writeAsBytesSync(bytes!);
    Process.runSync('pdftoppm', ['-r', '70', '-png', '$out/up.pdf', '$out/up']);
  });
  for (final (name, s) in cases) {
    for (final (fname, f) in [('a4', PdfPageFormat.a4), ('a3', PdfPageFormat.a3)]) {
      for (final colour in [false, true]) {
        testWidgets('$name $fname ${colour ? 'colour' : 'plain'}', (t) async {
          final b = s.book;
          final secs = [
            ...sectionsToPrint(b, kind: TtViewKind.classes, stream: s.streams.first),
            ...sectionsToPrint(b, kind: TtViewKind.teacher, teacher: s.teachers[1]),
            ...sectionsToPrint(b, kind: TtViewKind.subject, subject: s.subjects.first),
            ...sectionsToPrint(b, kind: TtViewKind.full, poster: true, day: 1),
          ];
          final bytes = await t.runAsync(() => timetablePdf(b, school: 'Eduxal Demo School', sections: secs, colour: colour, format: f, printed: DateTime(2026, 12, 31)));
          final base = '$out/$name-$fname-${colour ? 'c' : 'p'}';
          File('$base.pdf').writeAsBytesSync(bytes!);
          Process.runSync('pdftoppm', ['-r', fname == 'a3' ? '60' : '85', '-png', '$base.pdf', base]);
        });
      }
    }
  }
}
