// Pictures (phone 390 and wide 1280, the app's real theme and fonts) of the class and student pages: only when SHOTS names a folder
// (SHOTS=/some/folder flutter test test/classpages_shots_test.dart). They are not kept in the repository.
import 'package:eduxal_school/screens/class_exams.dart';
import 'package:eduxal_school/screens/class_board.dart' show classTabMemory;
import 'package:eduxal_school/screens/classes_stream.dart';
import 'package:eduxal_school/screens/grades.dart';
import 'package:eduxal_school/screens/student_page.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/ui/kit.dart' show forgetOpenDialogs;
import 'package:flutter/widgets.dart' show SizedBox, Size;
import 'package:flutter_test/flutter_test.dart';

import 'support/class_pages_school.dart';
import 'support/class_school.dart' show cid, stream;
import 'support/shots.dart';

void main() {
  setUp(() {
    classTabMemory.clear();
    studentTabMemory.clear();
    forgetOpenDialogs();
  });

  const phone = Size(390, 844), wide = Size(1280, 900);
  testWidgets('pictures of the student page', (t) async {
    await loadFonts(t);
    final s = await richSchool();
    for (final tab in ['overview', 'guardians', 'subjects', 'exams', 'assessments', 'assignments', 'homework']) {
      for (final (label, size) in [('phone', phone), ('wide', wide)]) {
        studentTabMemory.clear();
        await shoot(t, s, StudentPage(student: kidHex(0), tab: tab), size, 'student-$tab-$label');
        expect(t.takeException(), isNull, reason: '$tab $label');
      }
    }
  });

  testWidgets('pictures of the class pages', (t) async {
    await loadFonts(t);
    final s = await richSchool();
    final year = DateTime.now().year;
    final grade = hexOf(cid(10));
    for (final (label, size) in [('phone', phone), ('wide', wide)]) {
      classTabMemory.clear();
      classTabMemory[stream] = 'exams';
      await shoot(t, s, GradePage(grade: grade, year: year, stream: stream), size, 'grade-class-exams-$label');
      classTabMemory.clear();
      await shoot(t, s, const SizedBox(), size, 'none', write: false);
      await shoot(t, s, GradePage(grade: grade, year: year), size, 'grade-all-$label');
      classTabMemory.clear();
      classTabMemory[stream] = 'exams';
      await shoot(t, s, StreamPage(stream: stream), size, 'teacher-class-exams-$label');
      expect(t.takeException(), isNull, reason: label);
    }
    expect(classExams(s.db, stream).length, 2);
  });

  testWidgets('pictures at the extremes: 320 wide with text twice as large, and 1024', (t) async {
    await loadFonts(t);
    final s = await richSchool();
    final year = DateTime.now().year;
    await shoot(t, s, StudentPage(student: kidHex(0), tab: 'guardians'), const Size(320, 640), 'student-guardians-320-text2', text: 2);
    await shoot(t, s, const SizedBox(), const Size(320, 640), 'none', write: false);
    await shoot(t, s, StudentPage(student: kidHex(0)), const Size(1024, 768), 'student-overview-1024');
    await shoot(t, s, const SizedBox(), const Size(1024, 768), 'none', write: false);
    classTabMemory[stream] = 'exams';
    await shoot(t, s, GradePage(grade: hexOf(cid(10)), year: year, stream: stream), const Size(320, 640), 'grade-class-exams-320-text2', text: 2);
    expect(t.takeException(), isNull);
  });
}
