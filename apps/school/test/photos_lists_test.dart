// A person's photo (their initials until there is one) on every list of people: payments, unpaid students, waivers, failed M-Pesa prompts and
// medicine given.
import 'package:eduxal_school/screens/care_health.dart';
import 'package:eduxal_school/screens/office_fees.dart';
import 'package:eduxal_school/ui/filters.dart';
import 'package:eduxal_school/ui/person_row.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart';

Future<SchoolCtx> school() async {
  final s = await memorySchool(test: false);
  final now = DateTime.now().millisecondsSinceEpoch, year = DateTime.now().year;
  insertRow(s.db, 'curriculums', {'id': idOf(1), 'name': 'CBC'});
  insertRow(s.db, 'grades', {'id': idOf(10), 'curriculum': idOf(1), 'name': 'Grade 1', 'position': 0});
  insertRow(s.db, 'streams', {'id': idOf(20), 'grade': idOf(10), 'name': 'Blue', 'year': year, 'created': now, 'updated': now});
  insertRow(s.db, 'terms', {'id': idOf(30), 'year': year, 'number': 1, 'name': 'Term 1', 'starts': now - 86400000, 'ends': now + 60 * 86400000});
    insertRow(s.db, 'structures', {'id': idOf(80), 'name': 'Tuition', 'term': idOf(30), 'resource': 0, 'due': now, 'status': 1, 'staff': idOf(90), 'created': now, 'updated': now});
  for (var i = 0; i < 3; i++) {
    insertRow(s.db, 'students', {'id': idOf(40 + i), 'name': 'Student ${i + 1}', 'number': 1 + i, 'gender': 1, 'status': 0, 'created': now, 'updated': now});
    insertRow(s.db, 'placements', {'stream': idOf(20), 'student': idOf(40 + i), 'joined': now});
    insertRow(s.db, 'payments', {'id': idOf(50 + i), 'student': idOf(40 + i), 'amount': 100000, 'method': 0, 'paid': now - i * 1000, 'status': 1, 'created': now});
    insertRow(s.db, 'waivers', {'id': idOf(60 + i), 'student': idOf(40 + i), 'kind': 0, 'percent': 10, 'starts': idOf(30), 'staff': idOf(90), 'created': now, 'updated': now});
    insertRow(s.db, 'requests', {'id': idOf(70 + i), 'checkout': 'c$i', 'student': idOf(40 + i), 'phone': '+254700000000', 'amount': 100000, 'status': 3, 'user': idOf(90), 'created': now, 'updated': now});
    insertRow(s.db, 'invoices', {'id': idOf(100 + i), 'student': idOf(40 + i), 'structure': idOf(80), 'number': 1 + i, 'total': 500000, 'waived': 0, 'settled': 0, 'due': now, 'status': 0, 'created': now, 'updated': now});
    insertRow(s.db, 'visits', {'id': idOf(110 + i), 'student': idOf(40 + i), 'complaint': 'Headache', 'outcome': 0, 'staff': idOf(90), 'time': now, 'updated': now});
    insertRow(s.db, 'doses', {'id': idOf(120 + i), 'visit': idOf(110 + i), 'student': idOf(40 + i), 'item': idOf(130), 'name': 'Paracetamol', 'qty': 1, 'cost': 0, 'staff': idOf(90), 'given': now - i * 1000});
  }
  s.db.touch({'students', 'payments', 'waivers', 'requests', 'invoices', 'visits', 'doses', 'structures'});
  return s;
}

int faces(WidgetTester t) => find.byType(PersonPhoto).evaluate().length;

void main() {
  setUp(FilterState.forgetAll);
  for (final (label, size) in [('phone', const Size(390, 2400)), ('wide', const Size(1280, 1600))]) {
    for (final (tab, what) in [('payments', 'payments'), ('owing', 'unpaid students'), ('waivers', 'waivers'), ('todo', 'failed M-Pesa prompts')]) {
      testWidgets('$what show every student\'s photo or initials ($label)', (t) async {
        final s = await school();
        await pumpPage(t, s, FeesArea(only: true, tab: tab), size: size);
        expect(faces(t), greaterThanOrEqualTo(3), reason: what);
        expect(find.text('S'), findsWidgets, reason: 'initials until there is a photo');
        expect(t.takeException(), isNull);
      });
    }
    testWidgets('medicine given shows the student\'s photo or initials ($label)', (t) async {
      final s = await school();
      await pumpPage(t, s, const DispensaryPage(), size: size);
      expect(faces(t), greaterThanOrEqualTo(3));
      expect(t.takeException(), isNull);
    });
  }
}
