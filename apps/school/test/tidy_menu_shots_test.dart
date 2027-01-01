// Pictures (phone 390 and wide 1280, real fonts) of pages of the menu that draw no title: only when SHOTS names a folder
// (SHOTS=/some/folder flutter test test/tidy_menu_shots_test.dart). They are not kept in the repository.
import 'dart:io';

import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Scaffold;

import 'support/shell_kit.dart';

void main() {
  if (Platform.environment['SHOTS'] == null) {
    test('pictures are only made when SHOTS is set', () {}, skip: true);
    return;
  }
  for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 800))]) {
    shellTest('menu pages $label', (t) async {
      final s = schoolOf(whos.first, full: true);
      await pumpShell(t, s.id, size: size);
      for (final key in ['today', 'people.students', 'people.staff.teachers', 'academics', 'academics.grades', 'academics.exams', 'finance.fees', 'notices', 'settings.school', 'settings.academics', 'admin.health']) {
        School.of(t.element(find.byType(Scaffold).first)).openSection(key);
        for (var i = 0; i < 4; i++) {
          await t.pump(const Duration(milliseconds: 400));
        }
        await snap(t, 'menu-${key.replaceAll('.', '-')}-$label');
      }
    });
  }
}
