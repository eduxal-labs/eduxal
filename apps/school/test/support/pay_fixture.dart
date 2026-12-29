// A school with pay, loans, advances and payouts for the widget tests of loans and payouts (and their pictures, when SHOTS is set to a folder:
// the pictures are not kept in the repository).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/data/user_store.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/ui/kit.dart' show schoolTheme;
import 'package:eduxal_school/ui/scope.dart';

const me = '0a0a0a0a0a0a0a0a0a0a0a0a';
Uint8List id(int n) => Uint8List.fromList([for (var i = 0; i < 12; i++) i == 11 ? n : 0]);
final now = DateTime.now().millisecondsSinceEpoch;
int ym(int back) {
  final d = DateTime(DateTime.now().year, DateTime.now().month - back);
  return d.year * 100 + d.month;
}

final thisMonth = ym(0), lastMonth = ym(1), nextMonth = ym(-1);
final outDir = Platform.environment['SHOTS'];
late Map<String, dynamic> raw;

void ins(Db db, String table, Map<String, Object?> row) {
  final all = <String, Object?>{};
  for (final c in db.select('PRAGMA table_info("$table")')) {
    final n = c['name'] as String;
    if (row.containsKey(n)) {
      all[n] = row[n];
    } else if (c['notnull'] == 1 && c['dflt_value'] == null) {
      final t = (c['type'] as String).toUpperCase();
      all[n] = t.contains('BLOB') ? id(0) : t.contains('TEXT') ? '' : 0;
    }
  }
  db.execute('INSERT INTO "$table" (${all.keys.map((k) => '"$k"').join(',')}) VALUES (${all.keys.map((_) => '?').join(',')})', all.values.toList());
}

List<Map<String, Object?>> grants(Map<String, List<String>> want) {
  final out = <Map<String, Object?>>[];
  for (final r in raw['resources'] as List) {
    final w = want[r['name']];
    if (w == null) continue;
    for (final a in r['actions'] as List) {
      if (w.contains(a['key'])) out.add({'r': r['n'], 'a': a['n'], 's': 0, 'o': null, 'g': null, 'u': null});
    }
  }
  return out;
}

/// The bursar: pay, runs, advances, loans (enter, pay, change), payouts (prepare, record, settle), settings.
const bursar = <String, List<String>>{
  'pay': ['list', 'view', 'set', 'save', 'many'],
  'runs': ['list', 'view', 'create', 'refresh', 'pay', 'repay', 'discard', 'recover'],
  'payslips': ['list', 'view', 'mine'],
  'advances': ['list', 'request', 'withdraw', 'pay'],
  'payrules': ['view', 'set'],
  'staff': ['list', 'view'],
  'staffloans': ['list', 'enter', 'pay', 'change', 'skip', 'repay', 'takeall'],
  'loanevents': ['list'],
  'loanlimits': ['view', 'detail'],
  'overs': ['list'],
  'disbursements': ['list', 'prepare', 'cancel', 'retry', 'record', 'confirm', 'settle', 'recheck'],
  'dsteps': ['list'],
  'payset': ['view', 'limits', 'channel', 'pause'],
  'recon': ['list', 'resolve'],
};

/// The head teacher: approves (runs, advances, loans, payouts), and may send nothing.
const approver = <String, List<String>>{
  'pay': ['list', 'view'],
  'runs': ['list', 'view', 'approve'],
  'payslips': ['list', 'view'],
  'advances': ['list', 'approve', 'refuse'],
  'payrules': ['view'],
  'staff': ['list', 'view'],
  'staffloans': ['list', 'approve', 'refuse'],
  'loanevents': ['list'],
  'loanlimits': ['view', 'detail'],
  'overs': ['list'],
  'disbursements': ['list', 'approve'],
  'dsteps': ['list'],
  'payset': ['view'],
  'recon': ['list'],
};

/// Any staff member: their own pay, an advance and a loan.
const person = <String, List<String>>{
  'payslips': ['mine'],
  'pay': ['view'],
  'advances': ['list', 'request', 'withdraw'],
  'payrules': ['view'],
  'staffloans': ['list', 'request', 'withdraw', 'accept'],
  'loanevents': ['list'],
  'loanlimits': ['view'],
  'overs': ['list'],
  'disbursements': ['list'],
  'dsteps': ['list'],
};

Future<void> fonts() async {
  Future<void> load(String family, String path) async {
    final f = File(path);
    if (!f.existsSync()) return;
    final loader = FontLoader(family)..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await loader.load();
  }

  await load('packages/eduxal_core/Inter', '../../packages/eduxal_core/fonts/Inter.ttf');
  await load('packages/eduxal_core/PlusJakartaSans', '../../packages/eduxal_core/fonts/PlusJakartaSans.ttf');
  final home = Platform.environment['HOME'] ?? '';
  await load('packages/lucide_icons_flutter/Lucide', '$home/.pub-cache/hosted/pub.dev/lucide_icons_flutter-4.0.5/assets/lucide.ttf');
  final root = Platform.environment['FLUTTER_ROOT'] ?? '';
  await load('MaterialIcons', '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
}

int _n = 0;

/// Nine people (four with pay) and, for each of the things below, one row in every state that matters:
///  loans   110 Anne waiting, over the limit (400,000 asked, limit 360,000) · 111 Esther agreed, waiting for her to accept · 112 Brian being paid back (52,000 at 5,000, one short month) · 113 Grace (left) still owing
///  advances 60 Brian waiting (120,000: over the limit) · 63 Brian paid, 6,000 left · 62 Anne approved over the limit (with its reason)
///  payouts  120 prepared · 121 approved (simulated) · 122 approved (real M-Pesa) · 123 needs checking · 124 paid with a receipt (Brian's pay) · 125 failed · and one open difference
Future<SchoolCtx> school({Map<String, List<String>> can = bursar, bool owner = false, String? asUser, bool online = false, bool payoutsOn = false}) async {
  SharedPreferences.setMockInitialValues({});
  raw = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
  Schema.current = Schema.from(raw);
  final cat = Catalogue.parse(raw);
  final tokens = await TokenStore.open('loans${_n++}');
  final sync = SchoolSync.memory('aa' * 12, tokens, UserStore(Db.memory()));
  sync.forceOnline = online;
  final db = sync.db;
  final who = asUser ?? me;
  final people = [
    (bytesOf(me), 'Beatrice Bursar', 'Bursar', 0, 9500000),
    (id(2), 'Anne Wanjiru', 'Deputy Principal', 0, 12000000),
    (id(3), 'Brian Otieno', 'Teacher', 0, 8000000),
    (id(4), 'Caroline Achieng', 'Teacher', 0, null),
    (id(6), 'Esther Njeri', 'Teacher', 0, 7500000),
    (id(8), 'Grace Atieno', 'Teacher', 2, 7000000),
  ];
  for (final (u, name, title, status, basic) in people) {
    ins(db, 'users', {'id': u, 'name': name, 'phone': '+2547000000${u.last}'});
    ins(db, 'staff', {'user': u, 'title': title, 'status': status, 'created': now, 'updated': now});
    if (basic != null) ins(db, 'pay', {'user': u, 'basic': basic, 'staff': id(2), 'updated': now});
  }
  final school = bytesOf('aa' * 12);
  ins(db, 'settings', {'id': school, 'days': 31, 'updated': now});
  ins(db, 'payrules', {'id': school, 'cap': 100, 'open': 1, 'months': 12, 'staff': id(2), 'updated': now});
  ins(db, 'loanlimits', {'id': school, 'months': 3, 'staff': id(2), 'created': now, 'updated': now});
  ins(db, 'loanlimits', {'id': id(140), 'user': id(2), 'amount': 36000000, 'reason': 'Building a house for the family', 'staff': id(2), 'created': now, 'updated': now});
  // runs: last month paid (Brian's payslip has the loan instalment, short), this month a draft
  ins(db, 'runs', {'id': id(30), 'month': lastMonth, 'status': 2, 'creator': id(2), 'approver': id(2), 'payer': id(2), 'paid': now - 20 * 86400000, 'method': 1, 'created': now - 30 * 86400000, 'total': 8000000 - 300000, 'updated': now});
  ins(db, 'payslips', {
    'run': id(30), 'user': id(3), 'basic': 8000000, 'allowances': 0, 'deductions': 300000, 'net': 7700000,
    'lines': jsonEncode([[3, 'Loan instalment: School fees (left after: 49000.00)', 300000]]), 'expense': id(41),
  });
  ins(db, 'runs', {'id': id(31), 'month': thisMonth, 'status': 1, 'creator': id(2), 'approver': id(2), 'created': now, 'total': 7500000 + 7500000, 'updated': now});
  ins(db, 'payslips', {'run': id(31), 'user': id(3), 'basic': 8000000, 'allowances': 0, 'deductions': 500000, 'net': 7500000, 'lines': jsonEncode([[3, 'Loan instalment: School fees (left after: 44000.00)', 500000]])});
  ins(db, 'payslips', {'run': id(31), 'user': id(6), 'basic': 7500000, 'allowances': 0, 'deductions': 0, 'net': 7500000, 'lines': '[]'});
  // loans
  ins(db, 'staffloans', {'id': id(110), 'user': id(2), 'by': id(2), 'asked': 40000000, 'amount': 40000000, 'monthly': 2000000, 'months': 20, 'first': nextMonth, 'reason': 'Building a house for the family', 'status': 0, 'left': 0, 'created': now - 86400000, 'updated': now});
  ins(db, 'staffloans', {'id': id(111), 'user': id(6), 'by': id(6), 'asked': 6000000, 'amount': 6000000, 'monthly': 600000, 'months': 10, 'first': nextMonth, 'reason': 'Rent deposit', 'status': 1, 'approver': id(2), 'approved': now - 3600000, 'left': 0, 'created': now - 86400000 * 2, 'updated': now});
  ins(db, 'staffloans', {'id': id(112), 'user': id(3), 'by': id(3), 'asked': 5200000, 'amount': 5200000, 'monthly': 500000, 'months': 11, 'first': lastMonth, 'reason': 'School fees', 'status': 3, 'approver': id(2), 'approved': now - 40 * 86400000, 'accepted': now - 39 * 86400000, 'payer': bytesOf(me), 'paid': now - 38 * 86400000, 'method': 1, 'reference': 'SIMLOAN01', 'expense': id(42), 'left': 4900000, 'created': now - 41 * 86400000, 'updated': now});
  ins(db, 'loanevents', {'id': id(150), 'loan': id(112), 'kind': 6, 'amount': 5200000, 'created': now - 39 * 86400000, 'reason': 'KES 5,000 a month from $lastMonth'});
  ins(db, 'loanevents', {'id': id(151), 'loan': id(112), 'kind': 1, 'amount': 300000, 'due': 500000, 'month': lastMonth, 'run': id(30), 'created': now - 25 * 86400000});
  ins(db, 'loanevents', {'id': id(152), 'loan': id(112), 'kind': 1, 'amount': 500000, 'due': 500000, 'month': thisMonth, 'run': id(31), 'created': now});
  ins(db, 'staffloans', {'id': id(113), 'user': id(8), 'by': id(8), 'asked': 3000000, 'amount': 3000000, 'monthly': 500000, 'months': 6, 'first': lastMonth, 'reason': 'Medical', 'status': 3, 'approver': id(2), 'approved': now - 90 * 86400000, 'payer': bytesOf(me), 'paid': now - 80 * 86400000, 'method': 1, 'left': 2000000, 'created': now - 91 * 86400000, 'updated': now});
  // advances
  ins(db, 'advances', {'id': id(60), 'user': id(3), 'asked': 12000000, 'amount': 12000000, 'months': 6, 'reason': 'School fees', 'status': 0, 'left': 0, 'created': now - 3600000, 'updated': now});
  ins(db, 'advances', {'id': id(63), 'user': id(3), 'asked': 900000, 'amount': 900000, 'months': 3, 'reason': 'Medical', 'status': 2, 'left': 600000, 'approver': id(2), 'approved': now - 60 * 86400000, 'payer': id(2), 'paid': now - 59 * 86400000, 'method': 1, 'created': now - 61 * 86400000, 'updated': now});
  ins(db, 'advances', {'id': id(62), 'user': id(2), 'asked': 20000000, 'amount': 20000000, 'months': 6, 'reason': 'Land', 'status': 1, 'approver': bytesOf(me), 'approved': now - 3600000, 'left': 0, 'created': now - 86400000, 'updated': now});
  ins(db, 'overs', {'ref': id(62), 'kind': 0, 'limit': 12000000, 'before': 0, 'after': 20000000, 'over': 8000000, 'reason': 'The land deal closes this week', 'staff': bytesOf(me), 'created': now});
  ins(db, 'overs', {'ref': id(113), 'kind': 1, 'limit': 21000000, 'before': 0, 'after': 3000000, 'over': 0, 'reason': 'Agreed by the owner', 'staff': id(2), 'created': now});
  // payouts
  ins(db, 'channels', {'id': id(160), 'provider': 3, 'kind': 0, 'number': '600111', 'name': 'Staff payouts', 'status': 2});
  ins(db, 'channels', {'id': id(161), 'provider': 0, 'kind': 0, 'number': '522533', 'name': 'Test School', 'primary': 1, 'status': 2});
  ins(db, 'payset', {'id': school, 'enabled': payoutsOn ? 1 : 0, 'paused': 0, 'channel': payoutsOn ? id(160) : null, 'per': 5000000, 'day': 20000000, 'balance': 15000000, 'balance_at': now - 600000, 'updated': now});
  void payout(int n, int purpose, Uint8List user, int provider, int state, int amount, {Map<String, Object?> more = const {}}) => ins(db, 'disbursements', {
    'id': id(n), 'purpose': purpose, 'user': user, 'provider': provider, 'method': provider == 0 ? 2 : 1, 'entitlement': amount, 'amount': amount, 'carry': 0, 'state': state, 'attempt': 1, 'hint': '+254••••${100 + n}', 'flag': 0,
    'preparer': bytesOf(me), 'checks': 0, 'created': now - (200 - n) * 60000, 'updated': now, ...more,
  });
  payout(120, 1, id(3), 2, 0, 3000000, more: {'ref': id(63)});
  payout(121, 2, id(6), 2, 1, 6000000, more: {'ref': id(111), 'approver': id(2), 'approved': now});
  payout(122, 0, id(6), 1, 1, 7500000, more: {'run': id(31), 'approver': id(2), 'approved': now});
  payout(123, 1, id(2), 2, 6, 2000000, more: {'ref': id(62), 'approver': id(2), 'approved': now, 'sender': id(6), 'sent': now - 7200000, 'reason': 'Nobody heard back when it was sent'});
  payout(124, 0, id(3), 2, 4, 7700000, more: {'run': id(30), 'receipt': 'SIMA1B2C3D', 'approver': id(2), 'approved': now - 86400000, 'sender': id(6), 'sent': now - 86400000, 'settled': now - 86400000, 'expense': id(41)});
  payout(125, 1, id(6), 1, 5, 1000000, more: {'reason': 'The balance is insufficient (2001)', 'approver': id(2), 'approved': now - 86400000});
  ins(db, 'recon', {'key': 'stale:${hexOf(id(123))}', 'kind': 2, 'disbursement': id(123), 'detail': 'Sent more than a day ago and still not settled.', 'status': 0, 'created': now});
  ins(db, 'dsteps', {'id': id(170), 'disbursement': id(124), 'what': 'prepared', 'from': 0, 'state': 0, 'who': bytesOf(me), 'at': now - 2 * 86400000});
  ins(db, 'dsteps', {'id': id(171), 'disbursement': id(124), 'what': 'approved', 'from': 0, 'state': 1, 'who': id(2), 'at': now - 86400000 - 1000});
  ins(db, 'dsteps', {'id': id(172), 'disbursement': id(124), 'what': 'result_paid', 'from': 2, 'state': 4, 'at': now - 86400000});
  db.touch({'users', 'staff', 'pay', 'runs', 'payslips', 'advances', 'staffloans', 'loanevents', 'loanlimits', 'overs', 'payrules', 'settings', 'channels', 'payset', 'disbursements', 'recon', 'dsteps'});
  final access = Access.compute(db, who, cat, {'owner': owner, 'can': grants(can)});
  return SchoolCtx(id: 'aa' * 12, name: 'Test School', sync: sync, access: access, currency: 'KES', openSection: (_) {});
}

/// A page inside the open school at a size, in the app's theme.
Future<void> show(WidgetTester t, SchoolCtx s, Widget page, {Size size = const Size(390, 2600), Brightness light = Brightness.light, GlobalKey? key}) async {
  t.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  t.platformDispatcher.platformBrightnessTestValue = light;
  addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
  await t.pumpWidget(const SizedBox());
  await t.pumpWidget(RepaintBoundary(key: key, child: School(ctx: s, child: MaterialApp(debugShowCheckedModeBanner: false, theme: schoolTheme(), home: page))));
  await t.pumpAndSettle();
}

Future<void> picture(WidgetTester t, String name, GlobalKey key) async {
  if (outDir == null) return;
  await t.runAsync(() async {
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 1);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(outDir!).createSync(recursive: true);
    File('$outDir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

/// The changes the device has to send, by action name ("staffloans.request"): the sentence and the encoded arguments.
List<({String what, Uint8List args})> queued(SchoolCtx s, String action) {
  final out = <({String what, Uint8List args})>[];
  for (final r in s.db.select('SELECT "values" FROM changes WHERE status IN (0, 1) ORDER BY created, rowid')) {
    final v = jsonDecode(r['values'] as String) as Map;
    if ('${v['resource']}.${v['name']}' == action) out.add((what: '${v['what']}', args: Uint8List.fromList(base64.decode(v['args'] as String))));
  }
  return out;
}

Finder field(String key) => find.byKey(Key(key));
