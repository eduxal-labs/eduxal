// The student ID card setting against a real school engine on localhost, through the app's own sync code: a dean (who may change the school's
// settings) picks National style and two colours; the owner, a bursar and a fresh device all get it; a bursar is refused and the refusal puts
// their screen back; and a card is drawn from what synced. Not part of `flutter test`: see test_e2e/README.md.
//   flutter test --dart-define=SYNC=ws://localhost:8790 test_e2e/idcard_e2e_test.dart

// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:convert';
import 'dart:io';

import 'package:eduxal_school/data/access.dart' show Holder, Scope;
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/env.dart';
import 'package:eduxal_school/idcard/idcard_data.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protobuf/protobuf.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sync_e2e_test.dart' show adminPhone, base, call, randomPhone, signIn, until, Device;

Int64 n(int v) => Int64(v);
List<int> b(String hex) => bytesOf(hex);

/// Sends one action through the app's sync code; returns the refusal's code and sentence, or null when applied.
Future<(String, String)?> send(Device d, String table, String action, GeneratedMessage args) async {
  d.sync.act(table, action, args, what: '$table.$action');
  await d.settled();
  final row = d.sync.db.first('SELECT status, code, error FROM changes ORDER BY rowid DESC LIMIT 1');
  return row!['status'] == 3 ? (row['code'] as String? ?? 'refused', row['error'] as String? ?? '') : null;
}

Future<void> ok(Device d, String table, String action, GeneratedMessage args) async => expect(await send(d, table, action, args), isNull, reason: '$table.$action should apply');

void main() {
  test('the dean sets the card, every device gets it, a bursar is refused, and a card is made from it', () async {
    expect(syncBase, startsWith('ws://localhost'), reason: 'run with --dart-define=SYNC=ws://localhost:8790');
    expect(base, startsWith('http://localhost'));
    SharedPreferences.setMockInitialValues({});
    final j = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
    Catalogue.parse(j);
    Schema.from(j);
    final admin = await signIn(adminPhone, 'Admin Person');
    final a = admin['access'] as String;
    final stamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final (_, cur) = await call('POST', '/system/curriculums', token: a, json: {'name': 'Card $stamp', 'description': 'test'});
    final ownerPhone = randomPhone();
    final (s, sch) = await call('POST', '/system/schools', token: a, json: {'name': 'Card School', 'slug': 'card-$stamp', 'country': 'KE', 'owner': {'phone': ownerPhone, 'name': 'Olive Owner'}});
    expect(s, 201, reason: '$sch');
    final sid = sch['id'] as String;
    await call('PUT', '/system/schools/$sid/curriculums/${cur['id']}', token: a);
    final signed = await signIn(ownerPhone, 'Olive Owner');
    final owner = await Device.make(sid, signed);
    owner.sync.connect();
    await owner.live();
    await call('POST', '/schools/$sid/refresh', token: signed['access'] as String);

    Future<Device> join(String name, String title, String roleName) async {
      final phone = randomPhone();
      await ok(owner, 'staff', 'add', StaffAdd(phone: phone, name: name, title: title, teacher: false));
      final id = owner.sync.db.value('SELECT id FROM users WHERE phone = ?', [phone]);
      final role = owner.sync.db.value('SELECT id FROM roles WHERE name = ?', [roleName]);
      await ok(owner, 'relations', 'assign', RelationsAssign(role: b(hexOf(role)), scope: n(Scope.school), kind: n(Holder.user), holder: b(hexOf(id))));
      final d = await Device.make(sid, await signIn(phone, name));
      d.sync.connect();
      await d.live();
      await until(() => d.count('memberships', 'status = 0') > 0 || d.count('memberships', 'status = 1') > 0, what: 'invited', seconds: 20);
      if (d.count('memberships', 'status = 0') > 0) {
        d.sync.act('memberships', 'accept', MembershipsAccept(), what: 'Joined');
        await until(() => d.count('memberships', 'status = 1') > 0, what: 'joined', seconds: 20);
        await until(() => d.sync.link.toString().contains('live') && !d.sync.downloading, what: 'ready');
      }
      return d;
    }

    final dean = await join('Dee Dean', 'Dean', 'Dean of studies');
    final ben = await join('Ben Bursar', 'Bursar', 'Bursar');
    final standard = readIdSetting(owner.sync.db, 'Card School');
    expect([standard.chosen, standard.design], [false, 0], reason: 'nothing set: the standard card');

    // a bursar is refused, and the refusal puts the screen back
    ben.sync.act('idcard', 'set', IdcardSet(design: n(2), colors: '112233'), what: 'Student ID', local: (l) => l.put('idcard', {'id': bytesOf(sid), 'design': 2, 'colors': '112233', 'updated': 1}));
    await ben.settled();
    expect(readIdSetting(ben.sync.db, 'Card School').chosen, isFalse, reason: 'rolled back on the bursar\'s device');

    // the dean sets it
    await ok(dean, 'idcard', 'set', IdcardSet(design: n(4), colors: '14532D,FACC15', contact: '0712 345 678'));
    await until(() => readIdSetting(owner.sync.db, 'x').chosen && readIdSetting(ben.sync.db, 'x').chosen, what: 'setting synced', seconds: 20);
    for (final d in [owner, dean, ben]) {
      final v = readIdSetting(d.sync.db, 'x');
      expect([v.design, colorsText(v.colors), v.contact], [4, '14532D,FACC15', '0712 345 678']);
    }
    // a fresh device downloads the same
    final fresh = await Device.make(sid, signed);
    fresh.sync.connect();
    await fresh.live();
    expect(readIdSetting(fresh.sync.db, 'x').design, 4);

    // a card from what synced
    final stu = hexOf(newId());
    await ok(owner, 'students', 'admit', StudentsAdmit(id: b(stu), name: 'Amina Wanjiru', number: n(0), gender: n(1)));
    await until(() => dean.sync.db.count('SELECT count(*) FROM students WHERE id = ?', [b(stu)]) > 0, what: 'student synced', seconds: 20);
    final card = readIdCard(dean.sync.db, schoolId: sid, schoolName: 'Card School', student: stu, contact: readIdSetting(dean.sync.db, 'x').contact)!;
    expect(card.name, 'Amina Wanjiru');
    expect(card.sex, 'Female');
    expect(card.contact, '0712 345 678');
    expect(parseIdCardCode(card.code), (school: sid, student: stu));

    // back to the standard card
    expect(await send(ben, 'idcard', 'reset', IdcardReset()), isNotNull, reason: 'a bursar may not');
    await ok(dean, 'idcard', 'reset', IdcardReset());
    await until(() => !readIdSetting(owner.sync.db, 'x').chosen && !readIdSetting(ben.sync.db, 'x').chosen, what: 'reset synced', seconds: 20);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
