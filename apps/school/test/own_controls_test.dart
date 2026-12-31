// The app has ONE version of each control it touches (selects, search, date and time pickers, menus, dialogs, sheets, switches, sliders, chips for
// choosing, text fields, progress, tooltips, toasts), in the shared core's controls (controls.dart, pickers.dart, popover.dart). This test reads
// the sources of the school app and of the core and fails when a stock Material widget named below is used anywhere but in those files, so a new
// screen cannot bring a stock control back. It also fails on pill shapes (a radius of 99 or more, a stadium border) and on elevation.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The stock widgets and functions that have an own version. A name is matched as a whole word, not inside a longer one (ExSwitch is not Switch).
const _stock = [
  'showDatePicker',
  'showDateRangePicker',
  'showTimePicker',
  'DatePickerDialog',
  'TimePickerDialog',
  'DropdownButton',
  'DropdownButtonFormField',
  'DropdownButtonHideUnderline',
  'DropdownMenu',
  'DropdownMenuItem',
  'PopupMenuButton',
  'PopupMenuItem',
  'MenuAnchor',
  'MenuItemButton',
  'SubmenuButton',
  'SearchBar',
  'SearchAnchor',
  'TextField',
  'TextFormField',
  'AlertDialog',
  'SimpleDialog',
  'Dialog',
  'showDialog',
  'showModalBottomSheet',
  'showBottomSheet',
  'SnackBar',
  'Switch',
  'SwitchListTile',
  'CheckboxListTile',
  'RadioListTile',
  'Slider',
  'RangeSlider',
  'ChoiceChip',
  'FilterChip',
  'InputChip',
  'ActionChip',
  'Chip',
  'SegmentedButton',
  'CircularProgressIndicator',
  'LinearProgressIndicator',
  'RefreshProgressIndicator',
  'Tooltip',
  'FloatingActionButton',
  'ListTile',
  'StadiumBorder',
];

/// Files that may use them: the kit (the core's controls), where the stock widget sits inside the own one, and what is named with its reason.
const _allowed = <String, String>{
  'packages/eduxal_core/lib/src/theme.dart': 'the theme also styles the stock widgets the Console still uses',
  'packages/eduxal_core/lib/src/widgets/controls.dart': 'the kit: the own controls are built on these',
  'packages/eduxal_core/lib/src/widgets/pickers.dart': 'the kit: the own pickers',
  'packages/eduxal_core/lib/src/widgets/popover.dart': 'the kit: the sheet and the popover',
  'packages/eduxal_core/lib/src/widgets/dialogs.dart': 'the fallback of toast() when a test has no toast host (SnackBar), and the form sheet',
  // another piece of work is changing the departments pages at the same time: they take the own controls when it lands
  'apps/school/lib/screens/department_work.dart': 'the departments pages are changed by another piece of work',
  'apps/school/lib/screens/office_departments.dart': 'the departments pages are changed by another piece of work',
};

String _strip(String s) {
  // comments and the words inside quotes are not code
  var out = s.replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '');
  out = out.split('\n').map((l) => l.replaceFirst(RegExp(r'//.*$'), '')).join('\n');
  out = out.replaceAll(RegExp(r"'(?:[^'\\\n]|\\.)*'"), "''").replaceAll(RegExp(r'"(?:[^"\\\n]|\\.)*"'), '""');
  return out;
}

Iterable<File> _sources() sync* {
  final root = Directory.current.path.endsWith('apps/school') ? '../..' : '.';
  for (final dir in ['$root/apps/school/lib', '$root/packages/eduxal_core/lib']) {
    for (final f in Directory(dir).listSync(recursive: true)) {
      if (f is File && f.path.endsWith('.dart') && !f.path.endsWith('.g.dart') && !f.path.endsWith('.pb.dart')) yield f;
    }
  }
}

String _rel(File f) => f.path.replaceFirst(RegExp(r'^(\.\./\.\./|\./)'), '');

void main() {
  test('no stock control outside the kit', () {
    final bad = <String>[];
    for (final f in _sources()) {
      final rel = _rel(f);
      if (_allowed.containsKey(rel)) continue;
      final code = _strip(f.readAsStringSync());
      for (final name in _stock) {
        // `Switch(` and `Switch>` and `Switch,` are uses; a longer word that ends in the name (ExSwitch) is not
        final re = RegExp('(?<![A-Za-z0-9_\$.])$name(?![A-Za-z0-9_])');
        for (final m in re.allMatches(code)) {
          bad.add('$rel: $name (line ${code.substring(0, m.start).split('\n').length})');
        }
      }
    }
    expect(bad, isEmpty, reason: 'a stock control is used outside the kit; use the app\'s own (ExSelect, ExSearchField, pickDate, ExMenu, ExDialog, ExSwitch, ExSlider, ExChip, ExTextField, ExSpinner, ExHint ...):\n${bad.join('\n')}');
  });

  test('no pill shapes and no elevation shadows', () {
    final bad = <String>[];
    final pill = RegExp(r'BorderRadius\.circular\((9\d|[1-9]\d\d+)(\.0)?\)|Radius\.circular\((9\d|[1-9]\d\d+)(\.0)?\)');
    final shadow = RegExp(r'elevation:\s*[1-9]|shadowColor:|boxShadow:');
    for (final f in _sources()) {
      final rel = _rel(f);
      // photos, id cards and printed papers have their own shapes; the departments pages are another piece of work
      if (rel.contains('/idcard/') || rel.contains('paper_pdf') || rel.contains('/pdf') || _allowed.containsKey(rel)) continue;
      final code = _strip(f.readAsStringSync());
      for (final m in pill.allMatches(code)) {
        bad.add('$rel: a pill radius (line ${code.substring(0, m.start).split('\n').length})');
      }
      for (final m in shadow.allMatches(code)) {
        bad.add('$rel: a shadow (line ${code.substring(0, m.start).split('\n').length})');
      }
    }
    expect(bad, isEmpty, reason: 'buttons, tabs and chips are rectangles with a small radius (Rad in the core), badges Rad.badge; no elevation shadows:\n${bad.join('\n')}');
  });

  test('the allowed files exist (a list that names a file that is gone is wrong)', () {
    final root = Directory.current.path.endsWith('apps/school') ? '../..' : '.';
    for (final path in _allowed.keys) {
      expect(File('$root/$path').existsSync(), isTrue, reason: path);
    }
  });
}
