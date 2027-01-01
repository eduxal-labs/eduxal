// The old names of places are gone from every text a person reads (the source is searched, so a new one cannot slip back), and the
// empty-school corner that held the classes still has a way in.
import 'dart:io';

import 'package:eduxal_school/screens/academics.dart';
import 'package:eduxal_school/screens/office_terms.dart' show TermsArea;
import 'package:eduxal_school/sync/school.dart' show relaxHint;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart' show pumpPage;
import 'support/shell_kit.dart';

void main() {
  test('no text names a place that is not there any more', () {
    final banned = [
      "Roles and access",
      "School > ",
      "More > School",
      "go to School",
      "under School",
      "'School notices'",
      "Finance > Settings",
      "Administration > Settings",
      "Administration, Settings",
      "Administration, then Settings",
      "'Money'",
    ];
    final found = <String>[];
    // "Roles and access" was a place in the old menu; it is also, as the owner named it, a tab of one person's page and nowhere else
    const tabName = {'lib/people/person_facts.dart': 'Roles and access'};
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart') && !f.path.contains('/proto/'))) {
      // what a person reads is in the code, not in the comments
      final text = [for (final line in f.readAsLinesSync()) if (!line.trimLeft().startsWith('//')) line].join('\n');
      for (final b in banned) {
        if (text.contains(b) && tabName[f.path] != b) found.add('${f.path}: $b');
      }
    }
    expect(found, isEmpty);
    expect(relaxHint, allOf(contains('Settings'), contains('Finance')));
    expect(relaxHint, isNot(contains('Administration')));
    expect(relaxHint, isNot(contains('School')));
  });

  shellTest('before the first term, someone who keeps the timetables still has a way to the classes and bell times', (t) async {
    final owner = whos.first;
    final sync = schoolOf(owner);
    final s = SchoolCtx(id: 'a' * 24, name: 'Test', sync: sync, access: Access0.of(sync.db, owner), currency: 'KES', openSection: (_) {});
    await pumpPage(t, s, const AcademicsScreen());
    expect(find.text('No academic years yet'), findsOneWidget);
    expect(find.text('Classes and bell times'), findsOneWidget);
    await t.tap(find.text('Classes and bell times'));
    await t.pumpAndSettle();
    expect(find.byType(TermsArea), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
