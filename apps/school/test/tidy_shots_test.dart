// Pictures (phone 390 and wide 1280, real fonts) of Subjects under Settings, closed and open: only when SHOTS names a folder
// (SHOTS=/some/folder flutter test test/tidy_shots_test.dart). They are not kept in the repository.
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/settings/subjects_grades.dart';
import 'package:flutter/painting.dart' show Size;
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';

import 'support/shell_kit.dart' show startShellTests;
import 'support/shots.dart';
import 'support/tt_school.dart';

void main() {
  if (shotsDir == null) {
    test('pictures are only made when SHOTS is set', () {}, skip: true);
    return;
  }
  for (final (name, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 900))]) {
    testWidgets('subjects $name', (t) async {
      await startShellTests(t);
      await loadFonts(t);
      final s = await timetableSchool();
      await shoot(t, s, const SubjectsGradesPage(), size, 'subjects-closed-$name');
      await t.pumpWidget(const SizedBox());
      await shoot(t, s, SubjectsGradesPage(open: hexOf(Ids.form4)), Size(size.width, size.height + 500), 'subjects-open-$name');
    });
  }
}
