// Who sees what of the timetable: someone with the whole-school permission sees all four views; a teacher without it sees only their own
// lessons (and only the Teacher view, with nothing of other teachers); students and guardians see their class with the subjects they take.
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/school_timetable.dart';
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/timetable/tt_data.dart';
import 'package:flutter/painting.dart' show Size;
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';
import 'support/shell_kit.dart';
import 'support/tt_school.dart';

void main() {
  test('the book of one teacher has their lessons only, and a joint lesson they are in once', () async {
    final s = await timetableSchool();
    final full = TtBook.load(s.db, hexOf(Ids.tt), weekdays: [1, 2, 3, 4, 5]);
    final mine = full.only(teacher: hexOf(Ids.tom));
    expect(mine.lessons, isNotEmpty);
    expect(mine.lessons.every((l) => l.teachers.contains(hexOf(Ids.tom))), isTrue);
    expect(
      mine.lessons.where((l) => !l.isJoint).every((l) => l.teachers.length == 1),
      isTrue,
      reason: 'other teachers are there only as co-teachers of a joint lesson',
    );
    expect(mine.lessons.where((l) => l.isJoint).every((l) => l.teachers.length == 4), isTrue);
    expect(mine.lessons.where((l) => l.isJoint).length, 2, reason: 'the joint lesson and the double');
    final other = full.only(teacher: hexOf(Ids.ben));
    expect(other.lessons.any((l) => l.teachers.contains(hexOf(Ids.tom)) && !l.isJoint), isFalse);
    expect(full.only(teacher: 'ffffffffffffffffffffffff').lessons, isEmpty, reason: 'a person with no lessons sees none');
  });

  testWidgets('a teacher without the permission sees their own lessons in the Teacher view only', (t) async {
    await startShellTests(t);
    // a teacher who is not the owner and has no timetable permission: their lessons are those allocated to them
    final s = await timetableSchool(owner: false);
    s.db.execute('UPDATE allocations SET teacher = ? WHERE teacher = ?', [bytesOf(meHex), Ids.tom]);
    expect(mayReadWholeTimetable(s), isFalse);
    await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt)));
    expect(find.text('Full'), findsNothing, reason: 'no choice of views for someone who may only see their own');
    expect(find.text('Grades'), findsNothing);
    expect(find.text('Subjects'), findsNothing);
    expect(find.text('Teachers'), findsNothing);
    expect(find.text('Ben Kiprop'), findsNothing);
    expect(find.text('Tina Wanjiru'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('the owner sees all four views and everybody', (t) async {
    await startShellTests(t);
    final s = await timetableSchool();
    expect(mayReadWholeTimetable(s), isTrue);
    await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt)), size: const Size(1280, 800));
    for (final v in ['Full', 'Grades', 'Teachers', 'Subjects']) {
      expect(find.text(v), findsWidgets, reason: v);
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('the view and colour or plain that were chosen last are kept, and the page opens on them', (t) async {
    await startShellTests(t);
    final s = await timetableSchool();
    session.user.put('tt:view${s.id}', null);
    session.user.put('tt:colour${s.id}', null);
    await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt)), size: const Size(1280, 800));
    await t.tap(find.text('Subjects').first);
    await t.pumpAndSettle();
    expect(session.user.get('tt:view${s.id}'), 'subject');
    // another time the page opens on that view
    await t.pumpWidget(const SizedBox());
    await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt)), size: const Size(1280, 800));
    expect(
      ['Mathematics', 'Arabic', 'Business', 'Computer', 'English', 'Swimming'].any((n) => find.text(n).evaluate().isNotEmpty),
      isTrue,
      reason: 'the Subject view shows a subject',
    );
    session.user.put('tt:colour${s.id}', 'plain');
    await t.pumpWidget(const SizedBox());
    await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt)), size: const Size(1280, 800));
    expect(t.takeException(), isNull);
    session.user.put('tt:view${s.id}', null);
    session.user.put('tt:colour${s.id}', null);
  });
}
