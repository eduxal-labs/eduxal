// Engine-free checks for fixes made during the end-to-end pass (see test_e2e/README.md for the
// tests that need a local engine).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/screens/mpesa.dart';
import 'package:eduxal_school/screens/office_b_fees.dart';
import 'package:eduxal_school/screens/office_b_notices.dart';
import 'package:eduxal_school/sync/school.dart';

void main() {
  test('refusals read as sentences, never as codes', () {
    expect(plainReason('streams_exists', ''), startsWith('Something with the same name or number is already there'));
    expect(plainReason('students_not_found', ''), 'What this change refers to is no longer there.');
    expect(plainReason('forbidden', 'anything'), 'You do not have permission to do this.');
    expect(plainReason('not_a_draft', ''), 'Only a draft can be changed.');
    expect(plainReason('bad_args', 'name is too long'), 'Name is too long.');
    expect(plainReason('x', 'Already done!'), 'Already done!');
    expect(plainReason('', ''), 'The school refused this change.');
    expect(plainReason('some_new_code', ''), 'Some new code.');
  });

  test('payment channels from the API keep their main flag', () {
    final items = channelItems([
      {'id': 'a', 'primary': 1},
      {'id': 'b', 'primary': 0},
      {'id': 'c', 'primary': true},
      {'id': 'd'},
    ]);
    expect([for (final i in items) i['primary']], [true, false, true, false]);
    expect(items.first['id'], 'a');
  });

  test('notice files: accepted types and saved extensions', () {
    expect(fileMime('Term dates.PDF'), 'application/pdf');
    expect(fileMime('photo.jpeg'), 'image/jpeg');
    expect(fileMime('scan.heic'), 'image/heic');
    expect(fileMime('notes.txt'), isNull);
    expect(fileMime('noextension'), isNull);
    expect(fileExtension(Uint8List.fromList(utf8.encode('%PDF-1.7'))), 'pdf');
    expect(fileExtension(Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A])), 'png');
    expect(fileExtension(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0])), 'jpg');
    expect(fileExtension(Uint8List.fromList([...utf8.encode('RIFF'), 0, 0, 0, 0, ...utf8.encode('WEBP')])), 'webp');
    expect(fileExtension(Uint8List.fromList([0, 0, 0, 0x18, ...utf8.encode('ftypheic')])), 'heic');
    expect(fileExtension(Uint8List.fromList([1, 2, 3])), 'bin');
  });

  group('with the school schema', () {
    late Db db;
    late Schema schema;
    setUp(() {
      final raw = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
      db = Db.memory();
      schema = Schema.from(raw)..apply(db);
    });
    tearDown(() => db.close());

    test('required columns are known, so new local rows get stand-ins', () {
      final students = schema.tables['students']!;
      expect(students.required, containsAll(['id', 'name', 'number', 'status', 'created']));
      expect(students.required, isNot(contains('born')));
      expect(schema.tables['placements']!.required, isNot(contains('left')));
    });

    test('students who joined after a structure was published are counted for invoicing', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      final grade = bytesOf('01' * 12), other = bytesOf('02' * 12);
      final blue = bytesOf('11' * 12), red = bytesOf('12' * 12);
      final structure = bytesOf('aa' * 12);
      db.execute('INSERT INTO streams (id, grade, name, year, created, updated) VALUES (?, ?, ?, 2026, ?, ?)', [blue, grade, 'Blue', now, now]);
      db.execute('INSERT INTO streams (id, grade, name, year, created, updated) VALUES (?, ?, ?, 2026, ?, ?)', [red, other, 'Red', now, now]);
      void student(int n, List<int> stream, {int status = 0, int? left}) {
        final id = bytesOf(n.toRadixString(16).padLeft(24, '0'));
        db.execute('INSERT INTO students (id, name, number, gender, status, created, updated) VALUES (?, ?, ?, 0, ?, ?, ?)', [id, 'S$n', n, status, now, now]);
        db.execute('INSERT INTO placements (stream, student, joined, "left") VALUES (?, ?, ?, ?)', [stream, id, now, left]);
        if (n == 1) {
          db.execute(
            'INSERT INTO invoices (id, student, structure, number, total, waived, due, status, created, updated, settled) VALUES (?, ?, ?, 1, 0, 0, 0, 0, ?, ?, 0)',
            [bytesOf('bb' * 12), id, structure, now, now],
          );
        }
      }

      student(1, blue); // invoiced already
      student(2, blue); // joined later
      student(3, blue, status: 1); // left the school
      student(4, blue, left: now); // moved out of the class
      student(5, red); // another grade
      expect(uninvoiced(db, {'id': structure, 'resource': 1, 'object': grade, 'status': 1}), 1);
      expect(uninvoiced(db, {'id': structure, 'resource': 2, 'object': red, 'status': 1}), 1);
      expect(uninvoiced(db, {'id': structure, 'resource': 0, 'object': null, 'status': 1}), 3); // 2, 4 and 5: still in the school
    });
  });
}
