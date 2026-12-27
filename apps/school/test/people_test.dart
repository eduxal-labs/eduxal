// People: owners made in System (invited or active) show everywhere people are listed, and adding a teacher starts with
// the people already in the school. Engine-free: the school schema in memory.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/people.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/screens/office_a_existing.dart';
import 'package:eduxal_school/screens/office_people.dart';

void main() {
  late Db db;
  final now = DateTime.now().millisecondsSinceEpoch;
  List<int> id(int n) => bytesOf(n.toRadixString(16).padLeft(24, '0'));

  void user(int n, String name) => db.execute('INSERT INTO users (id, name, phone) VALUES (?, ?, ?)', [id(n), name, '+2547000000$n']);
  void member(int n, {int owner = 0, int status = 1}) =>
      db.execute('INSERT INTO memberships (user, owner, status, created, updated) VALUES (?, ?, ?, ?, ?)', [id(n), owner, status, now, now]);
  void staff(int n, String title, {int status = 0}) =>
      db.execute('INSERT INTO staff (user, title, status, created, updated) VALUES (?, ?, ?, ?, ?)', [id(n), title, status, now, now]);
  void teacher(int n) => db.execute('INSERT INTO teachers (user, created) VALUES (?, ?)', [id(n), now]);

  setUp(() {
    final raw = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
    db = Db.memory();
    Schema.from(raw).apply(db);
    user(1, 'Olive Owner'); // owner, never added as staff
    member(1, owner: 1);
    user(2, 'Bea Bursar'); // staff
    member(2);
    staff(2, 'Bursar');
    user(3, 'Tom Teacher'); // staff and teacher
    member(3);
    staff(3, 'Teacher');
    teacher(3);
    user(4, 'Pat Pending'); // an owner invited from System who has not accepted
    member(4, owner: 1, status: 0);
    user(5, 'Gina Guardian'); // only a parent
    member(5);
    db.execute('INSERT INTO guardians (student, user, kind, "primary", fees, pickup, created, updated) VALUES (?, ?, 0, 1, 1, 0, ?, ?)', [id(50), id(5), now, now]);
  });
  tearDown(() => db.close());

  test('an owner who was never added as staff is in the Staff list', () {
    final names = [for (final r in peopleData(db).staff) r.name];
    expect(names, containsAll(['Olive Owner', 'Bea Bursar', 'Tom Teacher']));
    expect(names, isNot(contains('Pat Pending')), reason: 'not active yet');
  });

  test('a pending owner invite is under Invites and says Owner', () {
    final invites = peopleData(db).invites;
    expect([for (final i in invites) i.name], ['Pat Pending']);
    expect(invites.single.title, 'Owner');
  });

  test('counts include owners who are not staff', () {
    expect(db.count(ownersWithoutStaffCount), 1);
  });

  test('adding a teacher offers people here who are not teachers yet, owners first', () {
    final names = [for (final p in peopleHere(db, teacher: true)) p.name];
    expect(names, ['Olive Owner', 'Bea Bursar']);
    final owner = peopleHere(db, teacher: true).first;
    expect(owner.role, 'Owner');
    expect(owner.staff, isFalse);
    expect(peopleHere(db, teacher: true).last.role, 'Bursar');
  });

  test('an owner with no staff row is not offered to someone who may not add staff', () {
    expect([for (final p in peopleHere(db, teacher: true, canAddStaff: false)) p.name], ['Bea Bursar']);
  });

  test('the list can be searched', () {
    expect([for (final p in peopleHere(db, teacher: true, query: 'bur')) p.name], ['Bea Bursar']);
    expect(peopleHere(db, teacher: true, query: 'zzz'), isEmpty);
  });

  test('adding staff who do not teach offers members with no staff row, never parents', () {
    final names = [for (final p in peopleHere(db, teacher: false)) p.name];
    expect(names, ['Olive Owner']);
  });

  test('a person picked from the list is found by id, already a member', () {
    final f = peopleHere(db, teacher: true).first.found;
    expect(f.exists, isTrue);
    expect(f.member, 1);
    expect(f.id, hexOf(id(1)));
  });
}
