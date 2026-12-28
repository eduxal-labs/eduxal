// The Finance settings against a real school engine on localhost: the only person in a school's office (an owner) is refused releasing
// their own purchase, switches "One person may do every step" on, then approves, releases, receives and closes it. A bursar cannot change
// the switch. Currency, time zone and teaching days are unchanged afterwards. Not part of `flutter test`: see test_e2e/README.md.
//   flutter test --dart-define=SYNC=ws://localhost:8790 test_e2e/finance_settings_e2e_test.dart

// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:convert';
import 'dart:io';

import 'package:eduxal_school/data/access.dart' show Holder, Scope;
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/env.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/screens/finance_settings.dart';
import 'package:eduxal_school/sync/school.dart' show relaxHint;
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protobuf/protobuf.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sync_e2e_test.dart' show adminPhone, base, call, randomPhone, signIn, until, Device;

const day = 86400000;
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
  test('a one-person office: refused, switches the setting on, then approves, releases, receives and closes; a bursar cannot change it', () async {
    expect(syncBase, startsWith('ws://localhost'), reason: 'run with --dart-define=SYNC=ws://localhost:8790');
    expect(base, startsWith('http://localhost'));
    SharedPreferences.setMockInitialValues({});
    final j = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
    Catalogue.parse(j);
    Schema.from(j);
    final admin = await signIn(adminPhone, 'Admin Person');
    final a = admin['access'] as String;
    final stamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final (_, cur) = await call('POST', '/system/curriculums', token: a, json: {'name': 'Fin $stamp', 'description': 'test'});
    final ownerPhone = randomPhone();
    final (s, sch) = await call('POST', '/system/schools', token: a, json: {'name': 'Small School', 'slug': 'fin-$stamp', 'country': 'KE', 'owner': {'phone': ownerPhone, 'name': 'Olive Owner'}});
    expect(s, 201, reason: '$sch');
    final sid = sch['id'] as String;
    await call('PUT', '/system/schools/$sid/curriculums/${cur['id']}', token: a);
    final signed = await signIn(ownerPhone, 'Olive Owner');
    final owner = await Device.make(sid, signed);
    owner.sync.connect();
    await owner.live();
    await call('POST', '/schools/$sid/refresh', token: signed['access'] as String);

    // a bursar, to show that only an owner can change the switch
    final bursarPhone = randomPhone();
    await ok(owner, 'staff', 'add', StaffAdd(phone: bursarPhone, name: 'Ben Bursar', title: 'Bursar', teacher: false));
    final bursarId = owner.sync.db.value('SELECT id FROM users WHERE phone = ?', [bursarPhone]);
    final role = owner.sync.db.value('SELECT id FROM roles WHERE name = ?', ['Bursar']);
    await ok(owner, 'relations', 'assign', RelationsAssign(role: b(hexOf(role)), scope: n(Scope.school), kind: n(Holder.user), holder: b(hexOf(bursarId))));
    final ben = await Device.make(sid, await signIn(bursarPhone, 'Ben Bursar'));
    ben.sync.connect();
    await ben.live();
    await until(() => ben.count('memberships', 'status = 0') > 0 || ben.count('memberships', 'status = 1') > 0, what: 'invited', seconds: 20);
    if (ben.count('memberships', 'status = 0') > 0) {
      ben.sync.act('memberships', 'accept', MembershipsAccept(), what: 'Joined');
      await until(() => ben.count('memberships', 'status = 1') > 0, what: 'joined', seconds: 20);
      await until(() => ben.sync.link.toString().contains('live') && !ben.sync.downloading, what: 'ready');
    }

    // the other settings, set first
    await ok(owner, 'settings', 'currency', SettingsCurrency(currency: 'UGX'));
    await ok(owner, 'settings', 'zone', SettingsZone(zone: 'Africa/Kampala'));
    await ok(owner, 'settings', 'days', SettingsDays(days: n(63)));
    await until(() => financeSettings(owner.sync.db).currency == 'UGX' && financeSettings(owner.sync.db).zone == 'Africa/Kampala', what: 'settings back', seconds: 20);

    // the only person in the office: asks, and cannot approve or release
    final pur = hexOf(newId()), need = hexOf(newId());
    await ok(owner, 'purchases', 'create', PurchasesCreate(id: b(pur), title: 'Chalk', payee: 'Shop'));
    await ok(owner, 'needs', 'add', NeedsAdd(id: b(need), purchase: b(pur), name: 'Chalk', quantity: n(10000), unit: 'box', price: n(5000), position: n(1)));
    await ok(owner, 'purchases', 'submit', PurchasesSubmit(id: b(pur)));
    final refusedApprove = await send(owner, 'purchases', 'approve', PurchasesApprove(id: b(pur)));
    expect(refusedApprove, isNotNull, reason: 'own request');
    expect(refusedApprove!.$2, contains(relaxHint), reason: 'an owner is told where the switch is');
    final refusedRelease = await send(owner, 'purchases', 'release', PurchasesRelease(id: b(pur), expense: b(hexOf(newId())), method: n(0)));
    expect(refusedRelease, isNotNull, reason: 'cannot release own purchase');

    // a bursar cannot change the switch
    final refusedBursar = await send(ben, 'settings', 'relax', SettingsRelax(relaxed: true));
    expect(refusedBursar, isNotNull, reason: 'owners only');
    expect(financeSettings(ben.sync.db).relaxed, isFalse, reason: 'rolled back on the bursar\'s device');

    // the owner switches it on, then does every step alone
    await ok(owner, 'settings', 'relax', SettingsRelax(relaxed: true));
    await ok(owner, 'purchases', 'approve', PurchasesApprove(id: b(pur)));
    await ok(owner, 'purchases', 'release', PurchasesRelease(id: b(pur), expense: b(hexOf(newId())), method: n(0)));
    await ok(owner, 'deliveries', 'receive', DeliveriesReceive(id: b(hexOf(newId())), need: b(need), quantity: n(10000), day: n(DateTime.now().millisecondsSinceEpoch ~/ day * day)));
    await ok(owner, 'purchases', 'close', PurchasesClose(id: b(pur), note: 'All of it arrived'));
    await until(() => owner.sync.db.count('SELECT count(*) FROM purchases WHERE id = ? AND status = 7', [b(pur)]) > 0, what: 'closed', seconds: 20);

    // nothing else was cleared
    await owner.settled();
    final v = financeSettings(owner.sync.db);
    expect((v.relaxed, v.currency, v.zone), (true, 'UGX', 'Africa/Kampala'));
    expect(owner.sync.db.value('SELECT days FROM settings'), 63, reason: 'teaching days unchanged');
    // and the same on the school's side: a fresh device downloads the same values
    final fresh = await Device.make(sid, signed);
    fresh.sync.connect();
    await fresh.live();
    final f = financeSettings(fresh.sync.db);
    expect((f.relaxed, f.currency, f.zone), (true, 'UGX', 'Africa/Kampala'));
    expect(fresh.sync.db.value('SELECT days FROM settings'), 63);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
