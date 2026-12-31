// Stage 4b: the shared rules, the new queries against the real school schema, and the medicine sheet.
import 'package:eduxal_core/eduxal_core.dart' show ExTextField;
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/screens/care_charges.dart' show thingsOf;
import 'package:eduxal_school/screens/care_health.dart';
import 'package:eduxal_school/screens/care_logic.dart';
import 'package:eduxal_school/sync/school.dart';

void main() {
  test('shares are whole cents that add up exactly', () {
    for (final (cost, n) in [(10001, 3), (1, 2), (999, 7), (100, 1), (0, 4)]) {
      final s = evenShares(cost, n);
      expect(s.fold<int>(0, (a, b) => a + b), cost, reason: '$cost over $n');
      expect(s.reduce((a, b) => a > b ? a : b) - s.reduce((a, b) => a < b ? a : b), lessThanOrEqualTo(1));
    }
    expect(evenShares(5, 0), isEmpty);
    expect(sharesProblem(10000, [5000, 5000]), isNull);
    expect(sharesProblem(10000, [5000, 4000]), contains('short by 1000'));
    expect(sharesProblem(10000, [6000, 5000]), contains('over by 1000'));
    expect(sharesProblem(10000, [10000, 0]), contains('more than zero'));
  });

  test('an allergy on record matches a medicine by name, either way round', () {
    final c = [
      {'kind': 0, 'name': 'Penicillin'},
      {'kind': 1, 'name': 'Asthma'},
      {'kind': 0, 'name': 'Ab'},
    ];
    expect(allergyFor(c, 'Penicillin V 250mg')?['name'], 'Penicillin');
    expect(allergyFor(c, 'penicillin')?['name'], 'Penicillin');
    expect(allergyFor(c, 'Paracetamol'), isNull);
    expect(allergyFor(c, 'Asthma spray'), isNull, reason: 'a condition is not an allergy');
    expect(allergyFor(c, 'Abc'), isNull, reason: 'very short names never match');
    expect(allergyFor(c, ''), isNull);
  });

  test('others learn only that a student is resting or away', () {
    expect(statusOnly({'outcome': 3}), 'Resting in the sick bay');
    expect(statusOnly({'outcome': 1}), 'Sent home');
    expect(statusOnly({'outcome': 0}), isNull);
    expect(hasDetails({'outcome': 3, 'complaint': ''}), isFalse, reason: 'hidden columns arrive empty');
    expect(hasDetails({'outcome': 3, 'complaint': null}), isFalse);
    expect(complaintOrStatus({'outcome': 3, 'complaint': ''}), 'Resting in the sick bay');
    expect(complaintOrStatus({'outcome': 3, 'complaint': 'Fever'}), 'Fever');
    expect(hasDetails({'outcome': 3, 'complaint': 'Fever'}), isTrue);
  });

  test('repeated offences count only the students who did it', () {
    final rows = [
      for (final p in [0, 0, 1, 2, 0]) {'student': 'a', 'sname': 'Amina', 'part': p},
      {'student': 'b', 'sname': 'Brian', 'part': 0},
      {'student': 'c', 'sname': 'Chege', 'part': null},
      {'student': 'c', 'sname': 'Chege', 'part': 0},
    ];
    expect(repeatOffences(rows), [('a', 'Amina', 3), ('c', 'Chege', 2)]);
    expect(repeatOffences(rows, min: 4), isEmpty);
  });

  test('reports group by week, month, term and year', () {
    final t = DateTime.utc(2027, 3, 3, 10).millisecondsSinceEpoch; // a Wednesday
    final next = DateTime.utc(2027, 3, 10).millisecondsSinceEpoch;
    final terms = [('Term 1', DateTime.utc(2027, 1, 4).millisecondsSinceEpoch, DateTime.utc(2027, 4, 2).millisecondsSinceEpoch)];
    expect(periodLabel(t, Period.week), 'Week of 2027-03-01');
    expect(periodLabel(t, Period.month), '2027-03');
    expect(periodLabel(t, Period.year), '2027');
    expect(periodLabel(t, Period.term, terms), 'Term 1');
    expect(periodLabel(DateTime.utc(2027, 6, 1).millisecondsSinceEpoch, Period.term, terms), 'Outside a term');
    expect(byPeriod([(t, 500), (t + 1000, 250), (next, 100)], Period.week), {'Week of 2027-03-08': (1, 100), 'Week of 2027-03-01': (2, 750)});
    expect(visitsByReason(['Headache, mild', 'headache.', 'Fever', ' ']), [('headache', 2), ('fever', 1)]);
  });

  test('amounts are typed in shillings and kept in cents', () {
    expect(parseCents('12.50'), 1250);
    expect(parseCents('1,200'), 120000);
    expect(parseCents('5.5'), 550);
    expect(parseCents('0'), isNull);
    expect(parseCents('-3'), isNull);
    expect(parseCents('abc'), isNull);
    expect(parseCents('1.234'), isNull);
  });

  test('refusals from the school read as sentences', () {
    expect(plainReason('allergy', ''), startsWith('This student has an allergy'));
    expect(plainReason('self_approval', ''), 'Someone else must approve a charge you reported.');
    expect(plainReason('waiting_stock', ''), contains('not connected'));
    expect(plainReason('shares_uneven', ''), contains('add up'));
  });

  group('with the school schema', () {
    late Db db;
    setUp(() {
      final raw = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
      db = Db.memory();
      Schema.from(raw).apply(db);
    });
    tearDown(() => db.close());

    test('medicine is what the dispensary store holds and has not expired; things are found in the records', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      final disp = bytesOf('d1' * 12), kitchen = bytesOf('d2' * 12), pana = bytesOf('a1' * 12), rice = bytesOf('a2' * 12), old = bytesOf('a3' * 12);
      db.execute('INSERT INTO stores (id, name, kind, created) VALUES (?, ?, 4, ?)', [disp, 'Dispensary', now]);
      db.execute('INSERT INTO stores (id, name, kind, created) VALUES (?, ?, 1, ?)', [kitchen, 'Kitchen', now]);
      for (final (id, store, name, bal) in [(pana, disp, 'Panadol', 8), (rice, kitchen, 'Rice', 9), (old, disp, 'Amoxil', 4)]) {
        db.execute('INSERT INTO stock (id, store, name, unit, low, balance, archived, created, updated) VALUES (?, ?, ?, ?, 2, ?, 0, ?, ?)', [id, store, name, 'tab', bal, now, now]);
      }
      db.execute('INSERT INTO batches (id, item, code, expiry, qty, received) VALUES (?, ?, ?, ?, 5, ?)', [bytesOf('b1' * 12), pana, 'A', now + 86400000, now]);
      db.execute('INSERT INTO batches (id, item, code, expiry, qty, received) VALUES (?, ?, ?, ?, 3, ?)', [bytesOf('b2' * 12), pana, 'B', now - 1000, now]);
      db.execute('INSERT INTO batches (id, item, code, expiry, qty, received) VALUES (?, ?, ?, ?, 4, ?)', [bytesOf('b3' * 12), old, 'C', now - 1000, now]);
      final m = {for (final x in medicineChoices(db)) x.name: x.left};
      expect(m, {'Amoxil': 0, 'Panadol': 5}, reason: 'kitchen stock is not medicine; expired batches are not offered');
      db.execute('INSERT INTO assets (id, name, tag, category, condition, status, created, updated) VALUES (?, ?, ?, ?, 0, 0, ?, ?)', [bytesOf('c1' * 12), 'Microscope', 'LAB-1', 'Laboratory', now, now]);
      db.execute('INSERT INTO assets (id, name, tag, category, condition, status, created, updated) VALUES (?, ?, ?, ?, 0, 0, ?, ?)', [bytesOf('c2' * 12), 'Mattress', 'BRD-1', 'Boarding', now, now]);
      expect([for (final t in thingsOf(db, 0)) t.name], ['Microscope LAB-1']);
      expect([for (final t in thingsOf(db, 2)) t.name], ['Mattress BRD-1']);
      expect(thingsOf(db, 3, 'pana').single.name, 'Panadol');
      expect(thingsOf(db, 1), isEmpty);
    });

    test('the tables and columns the screens read are in the contract', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      final s = bytesOf('01' * 12), ev = bytesOf('02' * 12), i = bytesOf('03' * 12), dmg = bytesOf('04' * 12), v = bytesOf('05' * 12);
      db.execute('INSERT INTO students (id, name, number, gender, status, created, updated) VALUES (?, ?, 1, 0, 0, ?, ?)', [s, 'Amina', now, now]);
      db.execute('INSERT INTO visits (id, student, complaint, outcome, staff, time, updated, obs, temp, follow, "left") VALUES (?, ?, ?, 3, ?, ?, ?, ?, 385, ?, NULL)', [v, s, 'Fever', s, now, now, 'tired', now]);
      db.execute('INSERT INTO doses (id, visit, student, item, name, qty, cost, staff, given) VALUES (?, ?, ?, ?, ?, 2, 500, ?, ?)', [i, v, s, i, 'Paracetamol', s, now]);
      db.execute('INSERT INTO cases (id, what, happened, category, severity, status, staff, created, updated) VALUES (?, ?, ?, 1, 2, 0, ?, ?, ?)', [ev, 'Pushing', now, s, now, now]);
      db.execute('INSERT INTO incidents (id, event, student, kind, description, status, staff, created, updated, part) VALUES (?, ?, ?, 1, ?, 0, ?, ?, ?, 0)', [i, ev, s, 'Pushing', s, now, now]);
      db.execute('INSERT INTO damages (id, event, kind, label, what, cost, loss, state, staff, created, updated) VALUES (?, ?, 4, ?, ?, 10001, 0, 0, ?, ?, ?)', [dmg, ev, 'Window', 'Broken', s, now, now]);
      db.execute('INSERT INTO shares (damage, student, amount, created) VALUES (?, ?, 5001, ?)', [dmg, s, now]);
      db.execute('INSERT INTO reversals (id, damage, student, kind, amount, reason, staff, created) VALUES (?, ?, ?, 1, 1001, ?, ?, ?)', [i, dmg, s, 'Shared', s, now]);
      // the queries the Health, Cases, Charges and family screens run
      expect(db.select('SELECT d.*, st.name AS sname FROM doses d JOIN students st ON st.id = d.student ORDER BY d.given DESC LIMIT 40'), hasLength(1));
      expect(db.select('SELECT i.*, st.name AS sname FROM incidents i JOIN students st ON st.id = i.student WHERE i.created > ?', [0]), hasLength(1));
      expect(db.select('SELECT d.*, (SELECT count(*) FROM shares h WHERE h.damage = d.id) AS people FROM damages d ORDER BY d.created DESC').first['people'], 1);
      final share = db.select('SELECT h.*, st.name AS sname, (SELECT coalesce(sum(r.amount), 0) FROM reversals r WHERE r.damage = h.damage AND r.student = h.student) AS undone FROM shares h JOIN students st ON st.id = h.student WHERE h.damage = ?', [dmg]).single;
      expect((share['amount'] as int) - (share['undone'] as int), 4000);
      expect(db.select('SELECT h.*, d.label, d.loss, d.state, d.fix, d.cost FROM shares h JOIN damages d ON d.id = h.damage WHERE h.student = ?', [s]), hasLength(1));
      expect(db.select('SELECT c.*, st.name AS sname FROM contacts c JOIN students st ON st.id = c.student WHERE c.event = ?', [ev]), isEmpty);
      expect(db.select('SELECT * FROM statements WHERE event = ?', [ev]), isEmpty);
      expect(db.select('SELECT * FROM levels ORDER BY rank, name'), isEmpty);
    });
  });

  testWidgets('medicine: an empty store says so; an allergy asks for a reason before it can be given', (t) async {
    t.view.physicalSize = const Size(900, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: Scaffold(body: GiveMedicine(choices: const [], conditions: const [], onGive: (a, b, c, d) {}))));
    expect(find.text('No medicine in the dispensary stock yet.'), findsOneWidget);

    final gave = <String>[];
    final penicillin = (id: [1], name: 'Penicillin V', left: 10), panadol = (id: [2], name: 'Panadol', left: 3);
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: GiveMedicine(
            choices: [penicillin, panadol],
            conditions: const [
              {'kind': 0, 'name': 'Penicillin'},
            ],
            onGive: (m, q, d, r) => gave.add('${m.name}|$q|$r'),
          ),
        ),
      ),
    ));
    await t.tap(find.text('Penicillin V'));
    await t.pump();
    expect(find.text('Allergy: Penicillin'), findsOneWidget);
    await t.tap(find.text('Give'));
    await t.pump();
    expect(gave, isEmpty, reason: 'no reason, no medicine');
    await t.enterText(find.widgetWithText(ExTextField, 'Why it is safe'), 'Doctor confirmed');
    await t.pump();
    await t.tap(find.text('Give'));
    await t.pump();
    expect(gave, ['Penicillin V|1|Doctor confirmed']);

    await t.tap(find.text('Panadol'));
    await t.pump();
    expect(find.text('Allergy: Penicillin'), findsNothing);
    await t.enterText(find.widgetWithText(ExTextField, '1'), '4');
    await t.pump();
    await t.tap(find.text('Give'));
    await t.pump();
    expect(gave, hasLength(1), reason: 'more than there is is not offered');
  });
}
