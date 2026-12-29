// Roles and relations, app against the real school engine. For every person (each default role,
// combinations of roles, custom roles, "only where" conditions of both kinds) this checks:
//   1. what the app shows: its sections, bar and More, computed from what the school synced;
//   2. that the app and the school agree: for each probe action the app's own check (Access.can)
//      says yes exactly when the school accepts it, and no exactly when the school refuses it
//      with "forbidden". A yes the school refuses is a button that fails; a no the school would
//      accept is a feature the person cannot reach. Both fail this test.
//   3. changes while the person is online: a role revoked, disabled, expired or a line removed
//      takes the sections away at once, and work queued offline under the old access is refused
//      and rolled back.
// Not part of `flutter test`: see test_e2e/README.md (needs the engine on localhost:8790).

// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'package:eduxal_school/screens/academics.dart' show termSectionsFor;
import 'package:eduxal_school/screens/finance.dart' show financeTabs;
import 'package:eduxal_school/screens/finance_data.dart' show hasFinance;
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/past.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/env.dart';
import 'package:eduxal_school/screens/children_data.dart' show kidOf, invoicesOf;
import 'package:eduxal_school/screens/children_pay.dart' show payHow;
import 'package:eduxal_school/screens/office_fees.dart' show FeesData;
import 'package:eduxal_school/screens/invoices_send.dart' show owing;
import 'package:eduxal_school/data/days.dart';
import 'package:eduxal_school/data/identifiers.dart';
import 'package:eduxal_school/timetable/generate_page.dart' show loadGenData;
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/ui/shell.dart' show sectionsFor, moreDestsFor, destsFor;
import 'package:eduxal_school/ui/today_items.dart' show computeToday;
import 'package:eduxal_school/ui/device_notify.dart' show newUpdates;
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protobuf/protobuf.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sync_e2e_test.dart' show base, adminPhone, call, randomPhone, signIn, until, Device;

const day = 86400000;
final today = DateTime.now().millisecondsSinceEpoch ~/ day * day;
const teachPath = 'student>students/<placements.student/stream>streams@allocations.teacher.stream';
const guardPath = 'student>students@guardians.user.student';

late String school, grade, maths, english, term;
late String blue, red;
/// store kind (records.ts STORE: 0 general, 1 kitchen, 2 library, 3 lab, 4 dispensary, 5 boarding) -> an item held in a store of that kind
final storeItem = <int, String>{};
const storeNames = ['general', 'kitchen', 'library', 'lab', 'dispensary', 'boarding'];
late String amina, brian, chege, dora;
final ids = <String, String>{}; // person -> user id (hex)
final signed = <String, Map>{}; // person -> tokens
final phones = <String, String>{};
late Device ownerDev;

String id() => hexOf(newId());

/// PHONES=<prefix> gives people fixed numbers (prefix + 2 digits), to sign in as them in the app
/// afterwards; otherwise random numbers.
const _fixed = String.fromEnvironment('PHONES');
var _n = 0;
String phoneFor(String person) => _fixed.isEmpty ? randomPhone() : '$_fixed${(++_n).toString().padLeft(2, '0')}';
List<int> b(String hex) => bytesOf(hex);

/// The app's view of one person's access, from their own device's synced rows.
Access accessOf(Device d, String person) => Access.compute(d.sync.db, ids[person]!, Catalogue.current!, d.sync.ready);

List<Place> studentChain(Device viewer, String student) {
  // the chain the student page builds: the student, their class (from the owner's full copy, the
  // viewer's own copy may hide it) and its grade
  final p = ownerDev.sync.db.first('SELECT stream FROM placements WHERE student = ? AND "left" IS NULL', [b(student)]);
  final st = p == null ? null : hexOf(p['stream']);
  return [(scope: Scope.student, object: student), if (st != null) (scope: Scope.stream, object: st), (scope: Scope.grade, object: grade)];
}

List<Place> streamChain(String stream) => [(scope: Scope.stream, object: stream), (scope: Scope.grade, object: grade)];

/// Sends one action and waits for the school's answer: null when applied, else the refusal code.
Future<String?> send(Device d, String table, String action, GeneratedMessage args) async {
  d.sync.act(table, action, args, what: '$table.$action');
  await d.settled();
  final row = d.sync.db.first('SELECT status, code FROM changes ORDER BY rowid DESC LIMIT 1');
  return row!['status'] == 3 ? (row['code'] as String? ?? 'refused') : null;
}

Future<void> ok(Device d, String table, String action, GeneratedMessage args) async {
  final code = await send(d, table, action, args);
  expect(code, isNull, reason: '$table.$action should apply');
}

bool _forbidden(String? code) => code == 'forbidden' || code == 'owners_only';

/// One probe: an action the app guards, on a target.
class Probe {
  Probe(this.name, this.table, this.action, this.chain, this.args, {this.store});
  /// The kind of the store the row is about, for the stock tables (a store limit compares it).
  final int? store;
  final String name;
  final String table;
  final String action;
  final List<Place> Function(Device d) chain;
  final GeneratedMessage Function() args;
}

List<Probe> probes() => [
  Probe('admit a student', 'students', 'admit', (_) => const [], () => StudentsAdmit(id: newId(), name: 'Probe Kid', number: Int64(0), gender: Int64(0))),
  Probe('edit Amina', 'students', 'edit', (d) => studentChain(d, amina), () => StudentsEdit(id: b(amina), name: 'Amina Ali')),
  Probe('edit Chege', 'students', 'edit', (d) => studentChain(d, chege), () => StudentsEdit(id: b(chege), name: 'Chege Kamau')),
  Probe('mark Amina late', 'attendance', 'mark', (d) => studentChain(d, amina), () => AttendanceMark(student: b(amina), day: Int64(today - 20 * day), status: Int64(1), reason: 'Probe')),
  Probe('mark Chege late', 'attendance', 'mark', (d) => studentChain(d, chege), () => AttendanceMark(student: b(chege), day: Int64(today - 20 * day), status: Int64(1), reason: 'Probe')),
  Probe('health note for Amina', 'conditions', 'add', (d) => studentChain(d, amina), () => ConditionsAdd(id: newId(), student: b(amina), kind: Int64(0), name: 'Probe', severity: Int64(0))),
  Probe('health note for Chege', 'conditions', 'add', (d) => studentChain(d, chege), () => ConditionsAdd(id: newId(), student: b(chege), kind: Int64(0), name: 'Probe', severity: Int64(0))),
  Probe('sick-bay visit for Amina', 'visits', 'log', (d) => studentChain(d, amina), () => VisitsLog(id: newId(), student: b(amina), complaint: 'Probe', outcome: Int64(0), time: Int64(DateTime.now().millisecondsSinceEpoch))),
  Probe('cash for Amina', 'payments', 'cash', (d) => studentChain(d, amina), () => PaymentsCash(id: newId(), student: b(amina), amount: Int64(100), paid: Int64(DateTime.now().millisecondsSinceEpoch))),
  Probe('a fee structure', 'structures', 'create', (_) => const [], () => StructuresCreate(id: newId(), name: 'Probe fees', term: b(term), scope: Int64(Scope.grade), object: b(grade), due: Int64(today + 30 * day))),
  Probe('a notice', 'notices', 'draft', (_) => const [], () => NoticesDraft(id: newId(), title: 'Probe', body: 'Probe', audience: Int64(3), targets: [NoticesDraft_TargetsItem(scope: Int64(0))])),
  Probe('a role', 'roles', 'create', (_) => const [], () => RolesCreate(id: newId(), name: 'Probe ${id().substring(16)}')),
  Probe('a term', 'terms', 'create', (_) => const [], () {
    final y = 2100 + DateTime.now().microsecond % 800;
    return TermsCreate(id: newId(), year: Int64(y), number: Int64(1), name: 'T $y', starts: Int64(DateTime.utc(y).millisecondsSinceEpoch), ends: Int64(DateTime.utc(y, 3).millisecondsSinceEpoch));
  }),
  Probe('incident about Amina', 'incidents', 'report', (d) => studentChain(d, amina), () => IncidentsReport(event: newId(), kind: Int64(0), description: 'Probe', ids: [newId()], students: [b(amina)])),
  for (var k = 0; k < 6; k++) ...[
    Probe('receive stock in the ${storeNames[k]} store', 'movements', 'receive', (_) => const [], () => MovementsReceive(id: newId(), item: b(storeItem[k]!), qty: Int64(1)), store: k),
    Probe('take stock out of the ${storeNames[k]} store', 'movements', 'out', (_) => const [], () => MovementsOut(id: newId(), item: b(storeItem[k]!), kind: Int64(1), qty: Int64(1)), store: k),
  ],
];

/// For each probe: the app's answer and the school's. Returns the disagreements in words.
Future<List<String>> disagreements(Device d, String person, {Set<String> only = const {}}) async {
  final out = <String>[];
  for (final p in probes()) {
    if (only.isNotEmpty && !only.contains(p.name)) continue;
    final app = accessOf(d, person).can(p.table, p.action, p.chain(d), p.store);
    final code = await send(d, p.table, p.action, p.args());
    final school = !_forbidden(code);
    if (app != school) out.add('$person / ${p.name}: app ${app ? 'shows it' : 'hides it'}, school ${school ? 'accepts' : 'refuses'}${code == null ? '' : ' ($code)'}');
  }
  return out;
}

/// Every "Needs you" item on Home asks for something this person may do.
const _asks = {
  'Apply ': ('payments', 'apply'),
  'Publish ': ('structures', 'publish'),
  'Decide on ': ('incidents', 'decide'),
  'Take register': ('registers', 'take'),
  'Create next term': ('terms', 'create'),
  'Timetable draft': ('timetables', 'publish'),
  'Publish reports': ('reports', 'publish_all'),
};
List<String> needsTheyCannotDo(Device d, String person) {
  final a = accessOf(d, person);
  return [
    for (final it in computeToday(d.sync.db, a).needs)
      for (final e in _asks.entries)
        if (it.title.startsWith(e.key) && !(e.key == 'Publish ' && it.title.startsWith('Publish reports')) && !a.anywhere(e.value.$1, e.value.$2) && !(e.key == 'Publish reports' && a.anywhere('reports', 'publish'))) '$person: "${it.title}" but no ${e.value.$1}.${e.value.$2}',
  ];
}

({List<String> bar, List<String> more, List<String> office, bool single}) view(Device d, String person) {
  final a = accessOf(d, person);
  final single = !a.hasClasses && !a.hasOffice;
  return (
    bar: [for (final s in sectionsFor(a)) s.key],
    more: [for (final m in moreDestsFor(a)) m.key],
    office: [for (final x in a.officeAreas) x.key],
    single: single,
  );
}

Future<Device> join(String person) async {
  final d = await Device.make(school, signed[person]!);
  d.sync.connect();
  await d.live();
  final me = b(ids[person]!);
  if (d.count('memberships', 'status = 0 AND user = ?', [me]) > 0) {
    d.sync.act('memberships', 'accept', MembershipsAccept(), what: 'Joined');
    await until(() => d.count('memberships', 'status = 1 AND user = ?', [me]) > 0, what: '$person joined', seconds: 20);
    await until(() => d.sync.link == Link.live && !d.sync.downloading, what: '$person ready');
    await d.settled();
  }
  return d;
}

String roleId(String name) => hexOf(ownerDev.sync.db.value('SELECT id FROM roles WHERE name = ?', [name]));

Future<void> give(String role, String person, {int scope = Scope.school, String? object, int? expires}) => ok(
  ownerDev,
  'relations',
  'assign',
  RelationsAssign(role: b(role), scope: Int64(scope), object: object == null ? null : b(object), kind: Int64(Holder.user), holder: b(ids[person]!), expires: expires == null ? null : Int64(expires)),
);

/// Waits until `person`'s device has taken in an access change (a reset and a new Ready).
Future<void> changed(Device d, bool Function() done, String what) async {
  await until(() => d.sync.link == Link.live && !d.sync.downloading && done(), what: what, seconds: 20);
}

void main() {
  setUpAll(() async {
    expect(syncBase, startsWith('ws://localhost'), reason: 'run with --dart-define=SYNC=ws://localhost:8790');
    expect(base, startsWith('http://localhost'));
    SharedPreferences.setMockInitialValues({});
    final j = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
    Catalogue.parse(j);
    Schema.from(j);

    final admin = await signIn(adminPhone, 'Admin Person');
    final a = admin['access'] as String;
    final stamp = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    final (_, cur) = await call('POST', '/system/curriculums', token: a, json: {'name': 'Roles $stamp', 'description': 'test', 'identifier': 'Assessment number', 'numeric': 1});
    final (_, g) = await call('POST', '/system/curriculums/${cur['id']}/grades', token: a, json: {'name': 'Grade 7'});
    grade = g['id'] as String;
    maths = (await call('POST', '/system/grades/$grade/subjects', token: a, json: {'name': 'Mathematics'})).$2['id'] as String;
    english = (await call('POST', '/system/grades/$grade/subjects', token: a, json: {'name': 'English'})).$2['id'] as String;
    phones['owner'] = phoneFor('owner');
    final (s, sch) = await call('POST', '/system/schools', token: a, json: {
      'name': 'Roles Test School',
      'slug': 'roles-$stamp',
      'country': 'KE',
      'owner': {'phone': phones['owner'], 'name': 'Olive Owner'},
    });
    expect(s, 201, reason: '$sch');
    school = sch['id'] as String;
    await call('PUT', '/system/schools/$school/curriculums/${cur['id']}', token: a);
    signed['owner'] = await signIn(phones['owner']!, 'Olive Owner');

    ownerDev = await Device.make(school, signed['owner']!);
    ownerDev.sync.connect();
    await ownerDev.live();
    final o = ownerDev;
    term = id();
    blue = id();
    red = id();
    await ok(o, 'terms', 'create', TermsCreate(id: b(term), year: Int64(2027), number: Int64(1), name: 'Term 1 2027', starts: Int64(DateTime.utc(2027, 1, 4).millisecondsSinceEpoch), ends: Int64(DateTime.utc(2027, 4, 2).millisecondsSinceEpoch)));
    await ok(o, 'streams', 'create', StreamsCreate(id: b(blue), grade: b(grade), name: 'Blue', year: Int64(2027)));
    await ok(o, 'streams', 'create', StreamsCreate(id: b(red), grade: b(grade), name: 'Red', year: Int64(2027)));
    // one store of each kind with an item (and some stock, so taking out works)
    for (var k = 0; k < 6; k++) {
      final store = id(), item = id();
      await ok(o, 'stores', 'add', StoresAdd(id: b(store), name: 'Probe ${storeNames[k]}', kind: Int64(k)));
      await ok(o, 'stock', 'add', StockAdd(id: b(item), store: b(store), name: 'Probe item $k', unit: 'kg', low: Int64(0)));
      await ok(o, 'movements', 'receive', MovementsReceive(id: newId(), item: b(item), qty: Int64(1000000)));
      storeItem[k] = item;
    }

    // people: name -> (title, teacher)
    const staff = {
      'tom': ('Teacher', true), // subject teacher of Blue maths + class teacher of Blue
      'tina': ('Teacher', true), // subject teacher only (Blue English)
      'gary': ('Teacher', true), // teaches Red maths, guardian of Dora
      'ben': ('Bursar', false), // bursar, guardian of Brian
      'nina': ('Nurse', false),
      'cara': ('Clerk', false), // custom role
      'dee': ('Deputy', false), // Deputy Principal
      'kim': ('Cook', false), // staff with no role
      'pia': ('Principal', false),
      'dan': ('Discipline master', false),
      'sam': ('Storekeeper', false),
      'cora': ('Cook', false), // the Cook role
      'lia': ('Librarian', false),
      'lex': ('Lab technician', false),
      'bo': ('Boarding master', false),
    };
    for (final e in staff.entries) {
      phones[e.key] = phoneFor(e.key);
      await ok(o, 'staff', 'add', StaffAdd(phone: phones[e.key], name: e.key, title: e.value.$1, teacher: e.value.$2));
    }
    amina = id();
    brian = id();
    chege = id();
    dora = id();
    await ok(o, 'students', 'admit', StudentsAdmit(id: b(amina), name: 'Amina Ali', number: Int64(0), gender: Int64(1), stream: b(blue)));
    await ok(o, 'students', 'admit', StudentsAdmit(id: b(brian), name: 'Brian Bett', number: Int64(0), gender: Int64(0), stream: b(blue)));
    await ok(o, 'students', 'admit', StudentsAdmit(id: b(chege), name: 'Chege Kamau', number: Int64(0), gender: Int64(0), stream: b(red)));
    await ok(o, 'students', 'admit', StudentsAdmit(id: b(dora), name: 'Dora Dida', number: Int64(0), gender: Int64(1), stream: b(red)));
    phones['pat'] = phoneFor('pat');
    await ok(o, 'guardians', 'link', GuardiansLink(student: b(amina), phone: phones['pat'], name: 'Pat Parent', kind: Int64(0), primary: true, fees: true, pickup: true));
    await ok(o, 'guardians', 'link', GuardiansLink(student: b(dora), phone: phones['gary'], name: '', kind: Int64(1), primary: true, fees: true, pickup: true));
    await ok(o, 'guardians', 'link', GuardiansLink(student: b(brian), phone: phones['ben'], name: '', kind: Int64(1), primary: true, fees: true, pickup: true));
    for (final p in phones.keys) {
      if (p == 'owner') continue;
      final u = o.sync.db.value('SELECT id FROM users WHERE phone = ?', [phones[p]]);
      expect(u, isNotNull, reason: '$p is a user');
      ids[p] = hexOf(u);
    }
    ids['owner'] = hexOf(o.sync.db.value('SELECT user FROM memberships WHERE owner = 1'));
    await ok(o, 'allocations', 'allocate', AllocationsAllocate(id: newId(), stream: b(blue), subject: b(maths), teacher: b(ids['tom']!), weekly: Int64(5), doubles: Int64(0)));
    await ok(o, 'allocations', 'allocate', AllocationsAllocate(id: newId(), stream: b(blue), subject: b(english), teacher: b(ids['tina']!), weekly: Int64(5), doubles: Int64(0)));
    await ok(o, 'allocations', 'allocate', AllocationsAllocate(id: newId(), stream: b(red), subject: b(maths), teacher: b(ids['gary']!), weekly: Int64(5), doubles: Int64(0)));
    await give(roleId('Class teacher'), 'tom', scope: Scope.stream, object: blue);
    await give(roleId('Bursar'), 'ben');
    await give(roleId('Nurse'), 'nina');
    await give(roleId('Deputy Principal'), 'dee');
    for (final e in {'pia': 'Principal', 'dan': 'Discipline master', 'sam': 'Storekeeper', 'cora': 'Cook', 'lia': 'Librarian', 'lex': 'Lab technician', 'bo': 'Boarding master'}.entries) {
      await give(roleId(e.value), e.key);
    }
    for (final p in phones.keys) {
      if (p != 'owner') signed[p] = await signIn(phones[p]!, p);
    }
    // ignore: avoid_print
    if (_fixed.isNotEmpty) print('PHONES $phones');
  });

  tearDownAll(() async {
    await ownerDev.sync.close();
  });

  // ---- 1 + 2: each default role and combination ----

  // What each default role sees, from the school's rules (services defaults.ts, access.ts):
  //  bar/more: the phone bar and More; office: the areas they hold (a write on the area's tables
  //  for the whole school); term: the sections inside a term; tabs: the Finance tabs.
  // Money is its own Finance tab, not an area inside a term; Charges (damages) goes to whoever may
  // report a damage; Requests is for those who ask for purchases or read their payslips but have no Finance.
  final expected = <String, ({List<String> bar, List<String> more, List<String> office, List<String> term, bool single})>{
    // the owner can do everything: Fees is inside Finance now, so it is not a term section
    'owner': (bar: ['today', 'students', 'academics', 'finance', 'more'], more: ['people', 'terms', 'roles', 'history', 'records', 'school'], office: ['people', 'roles', 'students', 'terms', 'exams', 'fees', 'notices', 'health', 'discipline', 'charges', 'records'], term: ['grades', 'exams', 'health', 'discipline', 'notices'], single: false),
    // Principal has every table: the same as an owner
    'pia': (bar: ['today', 'students', 'academics', 'finance', 'more'], more: ['pay', 'people', 'terms', 'roles', 'history', 'records', 'school'], office: ['people', 'roles', 'students', 'terms', 'exams', 'fees', 'notices', 'health', 'discipline', 'charges', 'records'], term: ['grades', 'exams', 'health', 'discipline', 'notices'], single: false),
    // class teacher and subject teacher: report incidents and damage; Requests for purchases and payslips
    'tom': (bar: ['today', 'classes', 'academics', 'requests', 'more'], more: ['pay', 'school'], office: ['discipline', 'charges'], term: ['grades', 'discipline'], single: false),
    // teacher
    'tina': (bar: ['today', 'classes', 'academics', 'requests', 'more'], more: ['pay', 'school'], office: ['discipline', 'charges'], term: ['grades', 'discipline'], single: false),
    // teacher and guardian
    'gary': (bar: ['today', 'children', 'classes', 'academics', 'more'], more: ['requests', 'pay', 'school'], office: ['discipline', 'charges'], term: ['grades', 'discipline'], single: false),
    // bursar: Finance (Fees inside it), damages charges; guardian of Brian
    'ben': (bar: ['today', 'children', 'finance', 'pay', 'school'], more: <String>[], office: ['fees', 'charges'], term: <String>[], single: false),
    // nurse: health, reports damage, dispensary stock (Records)
    'nina': (bar: ['today', 'academics', 'requests', 'pay', 'more'], more: ['records', 'school'], office: ['health', 'charges', 'records'], term: ['health'], single: false),
    // discipline master: incidents and damage charges
    'dan': (bar: ['today', 'academics', 'requests', 'pay', 'school'], more: <String>[], office: ['discipline', 'charges'], term: ['discipline'], single: false),
    // storekeeper: purchases and deliveries (Finance), stock and equipment (Records)
    'sam': (bar: ['today', 'finance', 'pay', 'records', 'school'], more: <String>[], office: ['records'], term: <String>[], single: false),
    // cook: menus and meals (Records) and the kitchen store
    'cora': (bar: ['today', 'requests', 'pay', 'records', 'school'], more: <String>[], office: ['records'], term: <String>[], single: false),
    // librarian: books and loans (Records)
    'lia': (bar: ['today', 'requests', 'pay', 'records', 'school'], more: <String>[], office: ['records'], term: <String>[], single: false),
    // lab technician: labs and apparatus (Records)
    'lex': (bar: ['today', 'requests', 'pay', 'records', 'school'], more: <String>[], office: ['records'], term: <String>[], single: false),
    // boarding master: houses and beds (Records)
    'bo': (bar: ['today', 'requests', 'pay', 'records', 'school'], more: <String>[], office: ['records'], term: <String>[], single: false),
    // guardian: nothing of finance, records or other children
    'pat': (bar: ['today', 'children', 'school'], more: <String>[], office: <String>[], term: <String>[], single: true),
    // staff with no role
    'kim': (bar: ['today', 'requests', 'pay', 'school'], more: <String>[], office: <String>[], term: <String>[], single: true),
  };

  for (final person in ['owner', 'tom', 'tina', 'gary', 'ben', 'nina', 'pat', 'kim', 'pia', 'dan', 'sam', 'cora', 'lia', 'lex', 'bo']) {
    test('$person: sections, bar and More match their roles; app and school agree on every probe', () async {
      final d = person == 'owner' ? ownerDev : await join(person);
      final v = view(d, person);
      final term = [for (final t in termSectionsFor(accessOf(d, person))) t.key];
      // ignore: avoid_print
      print('$person  bar=${v.bar}  more=${v.more}  office=${v.office}  term=$term  single=${v.single}');
      final want = expected[person];
      if (want != null) {
        expect(term, want.term, reason: '$person term sections');
        expect(v.office, want.office, reason: '$person office areas');
        expect(v.single, want.single, reason: '$person single page');
        if (!want.single) {
          expect(v.bar, want.bar, reason: '$person bar');
          expect(v.more, want.more, reason: '$person More');
        }
      }
      if (person == 'pat') {
        // a guardian sees nothing of finance or records, and only their own child
        final a = accessOf(d, 'pat');
        expect(hasFinance(a), isFalse);
        expect(destsFor(a).map((x) => x.key), ['children', 'school']);
        expect(a.children, [amina], reason: 'only Amina, not Brian, Chege or Dora');
        for (final t in ['expenses', 'tallies', 'runs', 'stock', 'damages', 'payslips']) {
          expect(a.anywhere(t, 'list'), isFalse, reason: t);
        }
        expect(d.count('students', '1 = 1'), 1, reason: 'only their child is on the device');
      }
      final asks = needsTheyCannotDo(d, person);
      expect(asks, isEmpty, reason: asks.join('\n'));
      final bad = await disagreements(d, person);
      expect(bad, isEmpty, reason: bad.join('\n'));
      if (d != ownerDev) await d.sync.close();
    });
  }

  test('dee (Deputy Principal): the app and the school agree', () async {
    final d = await join('dee');
    // ignore: avoid_print
    print('dee  ${view(d, 'dee')}');
    expect(view(d, 'dee').office, containsAll(['students', 'discipline']));
    final bad = await disagreements(d, 'dee');
    expect(bad, isEmpty, reason: bad.join('\n'));
    await d.sync.close();
  });

  // ---- custom roles and conditions ----

  test('custom role: a clerk who only records cash sees Fees, and only that works', () async {
    final role = id();
    await ok(ownerDev, 'roles', 'create', RolesCreate(id: b(role), name: 'Cash clerk'));
    final cat = Catalogue.current!;
    Future<void> line(String t, String a, {int? relation, String? path}) => ok(
      ownerDev,
      'permissions',
      'add',
      PermissionsAdd(role: b(role), resource: Int64(cat.table(t)!.id), action: Int64(cat.table(t)!.action(a)!.id), relation: relation == null ? null : Int64(relation), path: path),
    );
    await line('payments', 'cash');
    await line('students', 'list');
    await line('invoices', 'list');
    await give(role, 'cara');
    final d = await join('cara');
    final v = view(d, 'cara');
    expect(v.office, ['fees']);
    // Fees is a tab of Finance: the clerk reaches Finance from the bar, and Fees inside it
    expect(v.bar, ['today', 'finance', 'pay', 'school']);
    expect([for (final t in termSectionsFor(accessOf(d, 'cara'))) t.key], isEmpty, reason: 'nothing of money sits inside a term any more');
    expect(hasFinance(accessOf(d, 'cara')), isTrue);
    // Staff (held by everyone employed) adds their own purchase requests and payslips
    expect(financeTabs(accessOf(d, 'cara')), ['overview', 'fees', 'requests', 'salaries']);
    final bad = await disagreements(d, 'cara');
    expect(bad, isEmpty, reason: bad.join('\n'));
    expect(accessOf(d, 'cara').can('payments', 'cash', studentChain(d, amina)), isTrue);
    expect(accessOf(d, 'cara').anywhere('structures', 'create'), isFalse);

    // the owner takes the line away while Cara is online: Fees goes, cash is refused
    await ok(ownerDev, 'permissions', 'remove', PermissionsRemove(role: b(role), resource: Int64(cat.table('payments')!.id), action: Int64(cat.table('payments')!.action('cash')!.id)));
    await changed(d, () => view(d, 'cara').office.isEmpty, 'Fees gone after the line is removed');
    expect(view(d, 'cara').bar, ['today', 'requests', 'pay', 'school'], reason: 'staff still ask for purchases, and have their own Pay page');
    expect(await send(d, 'payments', 'cash', PaymentsCash(id: newId(), student: b(amina), amount: Int64(100), paid: Int64(DateTime.now().millisecondsSinceEpoch))), 'forbidden');
    await d.sync.close();
  });

  test('"only where I am guardian" (older condition): parents add health notes for their own child only', () async {
    final role = id();
    final cat = Catalogue.current!;
    await ok(ownerDev, 'roles', 'create', RolesCreate(id: b(role), name: 'Parent health'));
    await ok(ownerDev, 'permissions', 'add', PermissionsAdd(role: b(role), resource: Int64(cat.table('conditions')!.id), action: Int64(cat.table('conditions')!.action('add')!.id), relation: Int64(Rel.guardian)));
    await ok(ownerDev, 'relations', 'assign', RelationsAssign(role: b(role), scope: Int64(Scope.school), kind: Int64(Holder.everyone), holder: b(school)));
    for (final person in ['pat', 'gary', 'tina']) {
      final d = await join(person);
      final bad = await disagreements(d, person, only: {'health note for Amina', 'health note for Chege'});
      expect(bad, isEmpty, reason: bad.join('\n'));
      await d.sync.close();
    }
    // Pat (Amina's guardian) yes for Amina, no for Chege; checked above against the school
    final pat = await join('pat');
    expect(accessOf(pat, 'pat').can('conditions', 'add', studentChain(pat, amina)), isTrue);
    expect(accessOf(pat, 'pat').can('conditions', 'add', studentChain(pat, chege)), isFalse);
    // a condition never makes an Office section
    expect(view(pat, 'pat').office, isEmpty);
    await pat.sync.close();
    await ok(ownerDev, 'roles', 'delete', RolesDelete(id: b(role)));
  });

  test('"only where I am teacher of the class" (open builder, three links): only students in classes they teach', () async {
    final role = id();
    final cat = Catalogue.current!;
    await ok(ownerDev, 'roles', 'create', RolesCreate(id: b(role), name: 'Teacher health'));
    await ok(ownerDev, 'permissions', 'add', PermissionsAdd(role: b(role), resource: Int64(cat.table('conditions')!.id), action: Int64(cat.table('conditions')!.action('add')!.id), path: teachPath));
    await ok(ownerDev, 'permissions', 'add', PermissionsAdd(role: b(role), resource: Int64(cat.table('visits')!.id), action: Int64(cat.table('visits')!.action('log')!.id), path: guardPath));
    await ok(ownerDev, 'relations', 'assign', RelationsAssign(role: b(role), scope: Int64(Scope.school), kind: Int64(Holder.everyone), holder: b(school)));
    for (final person in ['tom', 'gary', 'pat', 'nina', 'kim']) {
      final d = await join(person);
      final bad = await disagreements(d, person, only: {'health note for Amina', 'health note for Chege', 'sick-bay visit for Amina'});
      expect(bad, isEmpty, reason: bad.join('\n'));
      await d.sync.close();
    }
    final tom = await join('tom'), gary = await join('gary');
    expect(accessOf(tom, 'tom').can('conditions', 'add', studentChain(tom, amina)), isTrue, reason: 'Tom teaches Blue');
    expect(accessOf(tom, 'tom').can('conditions', 'add', studentChain(tom, chege)), isFalse);
    expect(accessOf(gary, 'gary').can('conditions', 'add', studentChain(gary, chege)), isTrue, reason: 'Gary teaches Red');
    expect(accessOf(gary, 'gary').can('conditions', 'add', studentChain(gary, amina)), isFalse);
    await tom.sync.close();
    await gary.sync.close();
    await ok(ownerDev, 'roles', 'delete', RolesDelete(id: b(role)));
  });

  // ---- 3: changes while online ----

  test('role revoked while online: Fees goes at once; cash queued offline under the old role is refused and rolled back', () async {
    final d = await join('ben');
    expect(view(d, 'ben').office, ['fees', 'charges']);
    await d.sync.close();
    // offline: Ben records cash
    final off = d.restarted();
    final pay = newId();
    off.sync.act('payments', 'cash', PaymentsCash(id: pay, student: b(amina), amount: Int64(500), paid: Int64(DateTime.now().millisecondsSinceEpoch)), what: 'Cash from Pat', local: (l) {
      l.put('payments', {'id': pay, 'student': b(amina), 'amount': 500, 'status': 0});
    });
    expect(off.sync.waiting, 1);
    // meanwhile the bursar role is taken away
    await ok(ownerDev, 'relations', 'revoke', RelationsRevoke(role: b(roleId('Bursar')), scope: Int64(Scope.school), kind: Int64(Holder.user), holder: b(ids['ben']!)));
    off.sync.connect();
    await off.live();
    await off.settled();
    expect(off.sync.db.value('SELECT code FROM changes WHERE status = 3 ORDER BY rowid DESC LIMIT 1'), 'forbidden');
    expect(off.count('payments', 'id = ?', [pay]), 0, reason: 'the local copy is rolled back');
    expect(view(off, 'ben').office, isEmpty);
    expect(view(off, 'ben').bar, ['today', 'children', 'requests', 'pay', 'school'], reason: 'still a parent and staff: Requests, no Finance');

    // given back while online: Fees returns without a restart
    await give(roleId('Bursar'), 'ben');
    await changed(off, () => view(off, 'ben').office.contains('fees'), 'Fees back');
    final bad = await disagreements(off, 'ben', only: {'cash for Amina', 'a fee structure', 'admit a student'});
    expect(bad, isEmpty, reason: bad.join('\n'));
    await off.sync.close();
  });

  test('role disabled while online: the nurse loses Health, and gets it back when enabled', () async {
    final d = await join('nina');
    expect(view(d, 'nina').office, ['health', 'charges', 'records']);
    final nurse = roleId('Nurse');
    await ok(ownerDev, 'roles', 'enable', RolesEnable(id: b(nurse), enabled: false));
    await changed(d, () => view(d, 'nina').office.isEmpty, 'Health gone');
    expect(await send(d, 'visits', 'log', VisitsLog(id: newId(), student: b(amina), complaint: 'x', outcome: Int64(0), time: Int64(DateTime.now().millisecondsSinceEpoch))), 'forbidden');
    await ok(ownerDev, 'roles', 'enable', RolesEnable(id: b(nurse), enabled: true));
    await changed(d, () => view(d, 'nina').office.contains('health'), 'Health back');
    expect(await send(d, 'visits', 'log', VisitsLog(id: newId(), student: b(amina), complaint: 'x', outcome: Int64(0), time: Int64(DateTime.now().millisecondsSinceEpoch))), isNull);
    await d.sync.close();
  });

  test('a temporary role: register cover for Red works until it expires, then the app and school both say no', () async {
    final d = await join('tina');
    final until0 = DateTime.now().millisecondsSinceEpoch + 8000;
    await give(roleId('Class teacher'), 'tina', scope: Scope.stream, object: red, expires: until0);
    await changed(d, () => accessOf(d, 'tina').can('registers', 'take', streamChain(red)), 'cover arrives');
    expect(await send(d, 'registers', 'take', RegistersTake(stream: b(red), day: Int64(today - 30 * day), absent: [])), isNull);
    await Future<void>.delayed(Duration(milliseconds: until0 - DateTime.now().millisecondsSinceEpoch + 500));
    expect(accessOf(d, 'tina').can('registers', 'take', streamChain(red)), isFalse, reason: 'the app drops it at expiry');
    // the school refuses it from that moment too (engine 7cb5a54)
    final after = await send(d, 'registers', 'take', RegistersTake(stream: b(red), day: Int64(today - 31 * day), absent: []));
    expect(_forbidden(after), isTrue, reason: 'the school too (answered ${after ?? 'applied'})');
    await d.sync.close();
  });

  test('role held by everyone: every member gains it, and loses it when the holder is removed', () async {
    final role = id();
    final cat = Catalogue.current!;
    await ok(ownerDev, 'roles', 'create', RolesCreate(id: b(role), name: 'Notices for all'));
    await ok(ownerDev, 'permissions', 'add', PermissionsAdd(role: b(role), resource: Int64(cat.table('notices')!.id), action: Int64(cat.table('notices')!.action('draft')!.id)));
    final kim = await join('kim');
    expect(view(kim, 'kim').office, isEmpty);
    await ok(ownerDev, 'relations', 'assign', RelationsAssign(role: b(role), scope: Int64(Scope.school), kind: Int64(Holder.everyone), holder: b(school)));
    await changed(kim, () => view(kim, 'kim').office.contains('notices'), 'Notices for the cook');
    expect(view(kim, 'kim').single, isFalse);
    var bad = await disagreements(kim, 'kim', only: {'a notice'});
    expect(bad, isEmpty, reason: bad.join('\n'));
    await ok(ownerDev, 'relations', 'revoke', RelationsRevoke(role: b(role), scope: Int64(Scope.school), kind: Int64(Holder.everyone), holder: b(school)));
    await changed(kim, () => view(kim, 'kim').office.isEmpty, 'Notices gone');
    bad = await disagreements(kim, 'kim', only: {'a notice'});
    expect(bad, isEmpty, reason: bad.join('\n'));
    await kim.sync.close();
    await ok(ownerDev, 'roles', 'delete', RolesDelete(id: b(role)));
  });

  test('role held by a department: members gain it, and lose it when they leave the department', () async {
    final dept = id(), role = id();
    final cat = Catalogue.current!;
    await ok(ownerDev, 'departments', 'create', DepartmentsCreate(id: b(dept), name: 'Kitchen'));
    await ok(ownerDev, 'roles', 'create', RolesCreate(id: b(role), name: 'Kitchen health'));
    await ok(ownerDev, 'permissions', 'add', PermissionsAdd(role: b(role), resource: Int64(cat.table('visits')!.id), action: Int64(cat.table('visits')!.action('log')!.id)));
    await ok(ownerDev, 'relations', 'assign', RelationsAssign(role: b(role), scope: Int64(Scope.school), kind: Int64(Holder.department), holder: b(dept)));
    final kim = await join('kim');
    expect(view(kim, 'kim').office, isEmpty);
    await ok(ownerDev, 'assignments', 'add', AssignmentsAdd(staff: b(ids['kim']!), department: b(dept)));
    await changed(kim, () => view(kim, 'kim').office.contains('health'), 'Health through the department');
    var bad = await disagreements(kim, 'kim', only: {'sick-bay visit for Amina'});
    expect(bad, isEmpty, reason: bad.join('\n'));
    await ok(ownerDev, 'assignments', 'remove', AssignmentsRemove(staff: b(ids['kim']!), department: b(dept)));
    await changed(kim, () => view(kim, 'kim').office.isEmpty, 'Health gone after leaving');
    bad = await disagreements(kim, 'kim', only: {'sick-bay visit for Amina'});
    expect(bad, isEmpty, reason: bad.join('\n'));
    await kim.sync.close();
    await ok(ownerDev, 'roles', 'delete', RolesDelete(id: b(role)));
  });

  test('many roles at once: a teacher who is also class teacher, nurse, bursar and a parent', () async {
    await give(roleId('Nurse'), 'gary');
    await give(roleId('Bursar'), 'gary');
    await give(roleId('Class teacher'), 'gary', scope: Scope.stream, object: red);
    final d = await join('gary');
    final v = view(d, 'gary');
    // ignore: avoid_print
    print('gary (all)  $v');
    expect(v.office, ['fees', 'health', 'discipline', 'charges', 'records']);
    expect(v.bar, ['today', 'children', 'classes', 'academics', 'more']);
    expect(v.more, ['finance', 'pay', 'records', 'school']);
    final asks = needsTheyCannotDo(d, 'gary');
    expect(asks, isEmpty, reason: asks.join('\n'));
    final bad = await disagreements(d, 'gary');
    expect(bad, isEmpty, reason: bad.join('\n'));
    expect(accessOf(d, 'gary').can('registers', 'take', streamChain(red)), isTrue);
    expect(accessOf(d, 'gary').can('registers', 'take', streamChain(blue)), isFalse);
    await d.sync.close();
  });

  test('fees and M-Pesa: an invoice reaches the parent, the paybill shows, a prompt is paid and the balance follows', () async {
    // a stand-in for Safaricom, as in the engine's own suite
    final daraja = <(String, Map)>[];
    final fake = await HttpServer.bind(InternetAddress.loopbackIPv4, 8799);
    fake.listen((req) async {
      final raw = await utf8.decodeStream(req);
      final body = raw.isEmpty ? <String, dynamic>{} : jsonDecode(raw) as Map;
      daraja.add((req.uri.path, body));
      req.response.headers.contentType = ContentType.json;
      if (req.uri.path.startsWith('/oauth')) {
        req.response.write(jsonEncode({'access_token': 'tok', 'expires_in': '3599'}));
      } else if (req.uri.path.contains('stkpush')) {
        req.response.write(jsonEncode({'MerchantRequestID': 'm1', 'CheckoutRequestID': 'ws_CO_app${daraja.length}', 'ResponseCode': '0', 'CustomerMessage': 'Success'}));
      } else {
        req.response.write(jsonEncode({'ResponseCode': '0', 'ResponseDescription': 'Success'}));
      }
      await req.response.close();
    });
    try {
      final gary = await join('gary');
      final structure = id(), tuition = id();
      await ok(ownerDev, 'structures', 'create', StructuresCreate(id: b(structure), name: 'Grade 7 fees', term: b(term), scope: Int64(Scope.grade), object: b(grade), due: Int64(today + 30 * day)));
      await ok(ownerDev, 'fees', 'add', FeesAdd(id: b(tuition), structure: b(structure), name: 'Tuition', amount: Int64(1000000), optional: false, position: Int64(1)));
      await ok(ownerDev, 'structures', 'publish', StructuresPublish(id: b(structure)));
      // the parent's app: one invoice for Dora, the whole amount owed; nothing about other children
      await until(() => gary.count('invoices') > 0, what: 'invoice reaches the parent');
      final kid = kidOf(gary.sync.db, dora)!;
      var inv = invoicesOf(gary.sync.db, kid).single;
      expect(inv.balance, 1000000);
      // (Gary may also be Bursar by now, so another parent checks that parents see only their own)
      final pat = await join('pat');
      await until(() => pat.count('invoices') > 0, what: 'invoice reaches Pat');
      expect(pat.count('invoices', 'student <> ?', [b(amina)]), 0, reason: 'a parent sees only their own child\'s invoices');
      expect(accessOf(pat, 'pat').can('requests', 'push', studentChain(pat, dora)), isFalse, reason: 'and may not prompt for someone else\'s child');
      await pat.sync.close();
      // the office: the owner's Fees area counts it
      await until(() => ownerDev.count('invoices') >= 4, what: 'invoices for the grade');
      final fd = FeesData(ownerDev.sync.db);
      final owed = (ownerDev.sync.db.value('SELECT sum(total - waived - coalesce((SELECT sum(amount) FROM settlements WHERE invoice = i.id), 0)) FROM invoices i WHERE status IN (0, 1)') as int?) ?? 0;
      expect(fd.outstanding, owed, reason: 'credit from earlier probe payments is already applied');
      expect(fd.owingStudents, 4);
      // a paybill, set up over HTTP as the app's channel form does
      final paybill = '${600000 + Random().nextInt(300000)}';
      final (st, made) = await call('POST', '/schools/$school/channels', token: signed['owner']!['access'] as String, json: {'kind': 0, 'number': paybill, 'name': 'School fees', 'account': 'Invoice number', 'key': 'k', 'secret': 's', 'passkey': 'pk', 'sandbox': true});
      expect(st, 201, reason: '$made');
      await until(() => gary.count('channels', 'status = 2') > 0, what: 'paybill reaches the parent');
      expect(payHow(gary.sync.db, inv.number), contains('Business $paybill'));
      expect(payHow(gary.sync.db, inv.number), contains('Account ${inv.number}'));
      // the parent may prompt for Dora, not for a child who is not theirs
      expect(accessOf(gary, 'gary').can('requests', 'push', studentChain(gary, dora)), isTrue);
      final want = id();
      await ok(gary, 'requests', 'push', RequestsPush(id: b(want), student: b(dora), invoice: b(inv.id), phone: '+254712345678', amount: Int64(400000)));
      await until(() => ((gary.sync.db.value('SELECT checkout FROM requests WHERE id = ?', [b(want)]) as String?) ?? '').startsWith('ws_CO_'), what: 'prompt sent');
      final stk = daraja.lastWhere((d) => d.$1.contains('stkpush')).$2;
      expect(stk['Amount'], 4000);
      expect(stk['AccountReference'], '${inv.number}');
      final checkout = gary.sync.db.value('SELECT checkout FROM requests WHERE id = ?', [b(want)]) as String;
      final cb = await HttpClient().postUrl(Uri.parse(stk['CallBackURL'] as String));
      cb.headers.contentType = ContentType.json;
      cb.write(jsonEncode({
        'Body': {
          'stkCallback': {
            'MerchantRequestID': 'm1',
            'CheckoutRequestID': checkout,
            'ResultCode': 0,
            'ResultDesc': 'ok',
            'CallbackMetadata': {
              'Item': [
                {'Name': 'Amount', 'Value': 4000},
                {'Name': 'MpesaReceiptNumber', 'Value': 'APP${DateTime.now().millisecondsSinceEpoch}'},
                {'Name': 'TransactionDate', 'Value': 20261221101500},
                {'Name': 'PhoneNumber', 'Value': 254712345678},
              ],
            },
          },
        },
      }));
      expect((await cb.close()).statusCode, 200);
      // the parent's app: the prompt is paid, the payment is listed and the balance drops
      await until(() => gary.count('requests', 'id = ? AND status = 1', [b(want)]) > 0, what: 'prompt paid');
      await until(() => invoicesOf(gary.sync.db, kid).single.balance == 600000, what: 'balance follows');
      inv = invoicesOf(gary.sync.db, kid).single;
      expect(inv.status, 1, reason: 'part paid');
      expect(gary.count('payments', 'student = ? AND method = 1', [b(dora)]), 1);
      // and pays the rest in cash at the office
      await ok(ownerDev, 'payments', 'cash', PaymentsCash(id: newId(), student: b(dora), amount: Int64(600000), paid: Int64(DateTime.now().millisecondsSinceEpoch)));
      await until(() => invoicesOf(gary.sync.db, kid).single.status == 2, what: 'paid in full');
      await gary.sync.close();
    } finally {
      await fake.close(force: true);
    }
  });

  test('invoices go to guardians, teaching days reach the timetable maker, and the history reads back', () async {
    // invoices.send: the first open invoice with money left (from the fees test)
    final owed = owing(ownerDev.sync.db);
    expect(owed, isNotEmpty, reason: 'the fees test leaves invoices owing');
    final inv = owed.first.invoices.first;
    expect(inv.sent, isNull);
    await ok(ownerDev, 'invoices', 'send', InvoicesSend(id: b(inv.id)));
    await until(() => ownerDev.sync.db.value('SELECT sent FROM invoices WHERE id = ?', [b(inv.id)]) != null, what: 'invoices.sent syncs back');
    expect(owing(ownerDev.sync.db).firstWhere((o) => o.student == inv.student).invoices.first.fresh, isTrue, reason: 'the app holds back a second send');
    expect(await send(ownerDev, 'invoices', 'send', InvoicesSend(id: b(inv.id))), 'send_too_soon');

    // teaching days: Monday to Saturday, then back; the solver and the screens follow
    expect(readDays(ownerDev.sync.db), 31, reason: 'no settings row means Monday to Friday');
    await ok(ownerDev, 'settings', 'days', SettingsDays(days: Int64(63)));
    await until(() => readDays(ownerDev.sync.db) == 63, what: 'days sync back');
    expect(loadGenData(ownerDev.sync.db).input.days, [1, 2, 3, 4, 5, 6]);
    expect(daysWords(), 'Monday to Saturday');
    expect(await send(ownerDev, 'settings', 'days', SettingsDays(days: Int64(0))), 'days_invalid');
    final teacher = await join('tom');
    await until(() => readDays(teacher.sync.db) == 63, what: 'a teacher sees the days');
    expect(await send(teacher, 'settings', 'days', SettingsDays(days: Int64(31))), isNotNull, reason: 'a teacher may not change them');
    await teacher.sync.close();
    await ok(ownerDev, 'settings', 'days', SettingsDays(days: Int64(31)));
    await until(() => readDays(ownerDev.sync.db) == 31, what: 'back to Monday to Friday');

    // the history: newest first, filters, paging, CSV
    final token = signed['owner']!['access'] as String;
    final (st, page) = await call('GET', '/schools/$school/audit?limit=5', token: token);
    expect(st, 200, reason: '$page');
    final items = (page['items'] as List).cast<Map>();
    expect(items.length, 5);
    expect(page['next'], isNotNull);
    final cat = Catalogue.current!;
    expect(items.first['resource'], cat.table('settings')!.id, reason: 'the last change was the days');
    final (st2, older) = await call('GET', '/schools/$school/audit?limit=5&before=${page['next']}', token: token);
    expect(st2, 200);
    expect((older['items'] as List).first['id'], isNot(items.first['id']));
    final (st3, sent) = await call('GET', '/schools/$school/audit?resource=${cat.table('invoices')!.id}', token: token);
    expect(st3, 200);
    expect([for (final x in sent['items'] as List) x['resource']].toSet(), {cat.table('invoices')!.id});
    final (st4, _) = await call('GET', '/schools/$school/audit', token: signed['tom']!['access'] as String);
    expect(st4, 403, reason: 'a teacher has no audit.view');
    final req = await HttpClient().getUrl(Uri.parse('$base/schools/$school/audit/export'));
    req.headers.set('authorization', 'Bearer $token');
    final res = await req.close();
    final csv = await res.transform(utf8.decoder).join();
    expect(res.statusCode, 200);
    expect(csv.split('\n').first.toLowerCase(), contains('resource'));
    expect(csv.split('\n').length, greaterThan(5));
  });

  test('a student signs in: their phone invites them, they see only their own records, and guardians\' numbers are refused', () async {
    expect(await send(ownerDev, 'students', 'account', StudentsAccount(id: b(amina), phone: phones['pat'], name: '')), 'phone_is_guardian');
    final phone = phones['sam'] = phoneFor('sam');
    await ok(ownerDev, 'students', 'account', StudentsAccount(id: b(chege), phone: phone, name: 'Chege Kamau'));
    await until(() => ownerDev.sync.db.value('SELECT user FROM students WHERE id = ?', [b(chege)]) != null, what: 'students.user syncs to the office');
    ids['sam'] = hexOf(ownerDev.sync.db.value('SELECT user FROM students WHERE id = ?', [b(chege)]));
    signed['sam'] = await signIn(phone, 'Chege Kamau');
    final sam = await join('sam');
    final a = accessOf(sam, 'sam');
    expect(a.self, chege);
    expect(a.studentOnly, isTrue);
    expect(sam.count('students'), 1, reason: 'a student sees only their own record');
    expect(sam.count('guardians', 'student <> ?', [b(chege)]), 0);
    final v = view(sam, 'sam');
    expect(v.bar.first, 'today');
    expect(v.bar, contains('children'));
    expect(destsFor(a).firstWhere((d) => d.key == 'children').label, 'My work');
    expect(v.office, isEmpty, reason: 'no office work for a student');
    expect(a.children, [chege]);
    // the student's number cannot also be their guardian's, nor sign in a second student
    expect(await send(ownerDev, 'guardians', 'link', GuardiansLink(student: b(chege), phone: phone, name: '', kind: Int64(0), primary: false, fees: false, pickup: false)), 'phone_is_student');
    expect(await send(ownerDev, 'students', 'account', StudentsAccount(id: b(dora), phone: phone, name: '')), 'phone_in_use');
    // removing the sign-in takes the records off the student's device
    await ok(ownerDev, 'students', 'release', StudentsRelease(id: b(chege)));
    await until(() => sam.count('students') == 0, what: 'the student loses access', seconds: 20);
    await sam.sync.close();
  });

  test('student numbers: a whole-number admission number, and the curriculum\'s own number under its label', () async {
    final db = ownerDev.sync.db;
    final cn = numberForStream(db, blue);
    expect(cn?.label, 'Assessment number', reason: 'the curriculum\'s setting syncs to the school');
    expect(cn!.numeric, isTrue);
    expect(cn.scheme, hexOf(db.value('SELECT curriculum FROM grades WHERE id = ?', [b(grade)])));
    // admitted with the next free admission number and their assessment number
    final eva = id();
    await ok(ownerDev, 'students', 'admit', StudentsAdmit(id: b(eva), name: 'Eva Example', number: Int64(0), gender: Int64(1), stream: b(blue), identifier: '7001'));
    await until(() => ownerDev.count('identifiers', 'student = ? AND scheme = ? AND value = ?', [b(eva), cn.scheme, '7001']) > 0, what: 'the number syncs back');
    final n = db.value('SELECT number FROM students WHERE id = ?', [b(eva)]) as int;
    expect(n, greaterThan(0));
    // the same numbers again are refused, and so are letters
    expect(await send(ownerDev, 'students', 'admit', StudentsAdmit(id: newId(), name: 'Copy', number: Int64(n), gender: Int64(0), stream: b(blue))), 'number_taken');
    expect(await send(ownerDev, 'students', 'admit', StudentsAdmit(id: newId(), name: 'Copy two', number: Int64(0), gender: Int64(0), stream: b(blue), identifier: '7001')), 'identifier_taken');
    expect(await send(ownerDev, 'identifiers', 'add', IdentifiersAdd(student: b(brian), scheme: cn.scheme, value: 'A7')), 'identifier_not_numeric');
    // left out at admission, added later
    await ok(ownerDev, 'identifiers', 'add', IdentifiersAdd(student: b(brian), scheme: cn.scheme, value: '7002'));
    await until(() => ownerDev.count('identifiers', 'student = ? AND scheme = ?', [b(brian), cn.scheme]) > 0, what: 'added later');
    // a guardian sees it on the child's page and the report card
    final ben = await join('ben');
    await until(() => kidOf(ben.sync.db, brian)?.official != null, what: 'the guardian has it');
    expect(kidOf(ben.sync.db, brian)!.official, ('Assessment number', '7002'));
    await ben.sync.close();
  });

  test('device notifications: news that syncs in is announced once, never the first download, and muted kinds stay quiet', () async {
    final gary = await join('gary');
    final cat = Catalogue.current!;
    expect(newUpdates(gary.sync, ids['gary']!, cat), isNull, reason: 'the first download announces nothing');
    Future<void> cashForDora(int cents) async {
      final before = gary.count('payments', 'student = ?', [b(dora)]);
      await ok(ownerDev, 'payments', 'cash', PaymentsCash(id: newId(), student: b(dora), amount: Int64(cents), paid: Int64(DateTime.now().millisecondsSinceEpoch)));
      await until(() => gary.count('payments', 'student = ?', [b(dora)]) > before, what: 'payment reaches the parent');
    }
    await cashForDora(5000);
    final first = newUpdates(gary.sync, ids['gary']!, cat)!;
    expect(first.map((n) => n.$1), contains('Payment received'));
    expect(newUpdates(gary.sync, ids['gary']!, cat), isEmpty, reason: 'announced once');
    gary.store.put('mute:fees', '1');
    await cashForDora(6000);
    expect(newUpdates(gary.sync, ids['gary']!, cat), isEmpty, reason: 'fees are muted');
    gary.store.put('mute:fees', null);
    await gary.sync.close();
  });

  test('push: the school sends to the parent\'s device token, and reminders reach only those who have not read', () async {
    // a stand-in for Google (school/.dev.vars FCM_URL=http://localhost:8798, scripts/dev-vars.sh)
    final sent = <Map>[];
    final fake = await HttpServer.bind(InternetAddress.loopbackIPv4, 8798);
    fake.listen((req) async {
      final raw = await utf8.decodeStream(req);
      req.response.headers.contentType = ContentType.json;
      if (req.uri.path.endsWith('/token')) {
        req.response.write(jsonEncode({'access_token': 'g', 'expires_in': 3599, 'token_type': 'Bearer'}));
      } else {
        sent.add(((jsonDecode(raw) as Map)['message'] as Map));
        req.response.write(jsonEncode({'name': 'projects/eduxal-test/messages/${sent.length}'}));
      }
      await req.response.close();
    });
    // only members who have joined are notified
    final pat = await join('pat');
    try {
      // what the app's Push.start sends after sign-in
      final token = 'tok-pat-${DateTime.now().millisecondsSinceEpoch}';
      final (st, _) = await call('PATCH', '/account/sessions/current', token: signed['pat']!['access'] as String, json: {'push': token, 'mute': <String>[]});
      expect(st, anyOf(200, 204));
      List<Map> toPat() => sent.where((m) => m['token'] == token).toList();
      // a late mark for Amina reaches her guardian's phone, routed to the school and the child
      await ok(ownerDev, 'attendance', 'mark', AttendanceMark(student: b(amina), day: Int64(today), status: Int64(1), reason: 'Bus'));
      await until(() => toPat().any((m) => (m['data'] as Map)['kind'] == 'attendance'), what: 'attendance push to Pat');
      final att = toPat().firstWhere((m) => (m['data'] as Map)['kind'] == 'attendance');
      expect(att['data'], containsPair('school', school));
      expect(att['data'], containsPair('go', 'attendance'));
      expect(att['data'], containsPair('target', amina));
      expect((att['android'] as Map)['notification']['channel_id'], 'updates');
      // a notice to guardians, then a reminder for those who have not read it
      final notice = id();
      await ok(ownerDev, 'notices', 'draft', NoticesDraft(id: b(notice), title: 'Sports day', body: 'Friday, bring water.', audience: Int64(2), targets: [NoticesDraft_TargetsItem(scope: Int64(Scope.school))]));
      await ok(ownerDev, 'notices', 'publish', NoticesPublish(id: b(notice)));
      await until(() => toPat().any((m) => (m['data'] as Map)['go'] == 'notice' && (m['data'] as Map)['target'] == notice), what: 'notice push');
      final before = toPat().length;
      // the app offers Remind only to people who may: Pat may not
      expect(accessOf(pat, 'pat').anywhere('notices', 'remind'), isFalse);
      expect(await send(pat, 'notices', 'remind', NoticesRemind(notice: b(notice))), 'forbidden');
      expect(accessOf(ownerDev, 'owner').anywhere('notices', 'remind'), isTrue);
      await ok(ownerDev, 'notices', 'remind', NoticesRemind(notice: b(notice)));
      await until(() => toPat().length > before, what: 'reminder push');
      await until(() => ownerDev.sync.db.value('SELECT reminded FROM notices WHERE id = ?', [b(notice)]) != null, what: 'reminded synced');
      expect(await send(ownerDev, 'notices', 'remind', NoticesRemind(notice: b(notice))), 'remind_too_soon');
      // once Pat has read it, a later reminder would skip them: the read is recorded
      await ok(pat, 'reads', 'mark', ReadsMark(notice: b(notice)));
    } finally {
      await pat.sync.close();
      await fake.close(force: true);
    }
  });

  test('a child moves school: the guardian approves, the app keeps a note and the records, and lists the child under Past', () async {
    final pat = await join('pat');
    final t = id();
    // only a guardian (or staff who hold it) may approve; the school releases
    expect(accessOf(pat, 'pat').can('transfers', 'approve', studentChain(pat, amina)), isTrue);
    expect(accessOf(pat, 'pat').can('transfers', 'release', studentChain(pat, amina)), isFalse);
    await ok(ownerDev, 'transfers', 'release', TransfersRelease(student: b(amina), health: false, incidents: false, id: b(t)));
    // Amina owes fees from the test above: held until someone allowed lifts it
    if (ownerDev.count('transfers', 'id = ? AND status = 1', [b(t)]) > 0) {
      expect(accessOf(pat, 'pat').can('transfers', 'override', studentChain(pat, amina)), isFalse);
      await ok(ownerDev, 'transfers', 'override', TransfersOverride(transfer: b(t)));
    }
    await until(() => pat.count('transfers', 'id = ?', [b(t)]) > 0, what: 'pat sees the transfer');
    await ok(pat, 'transfers', 'approve', TransfersApprove(transfer: b(t), health: true));
    await until(() => pat.count('transfers', 'id = ? AND status = 3', [b(t)]) > 0, what: 'transfer ready', seconds: 20);
    // the session hook ran on the new rows: a note for Amina, records not saved yet
    final missing = notePast(pat.sync, pat.store);
    expect(missing, contains(t));
    final note = pat.store.getJson('past:$t')!;
    expect(note['name'], startsWith('Amina'));
    expect(note['school'], school);
    // Pat's device has no school list here, so Amina counts as "left a school I no longer belong to"
    expect(pastKids(pat.store).map((k) => k.transfer), contains(t));
    // the package the app saves: the records as the new school receives them
    final (st, pkg) = await call('GET', '/schools/$school/files/transfers/$t/package', token: signed['pat']!['access'] as String);
    expect(st, 200, reason: '$pkg');
    expect(pkg['student']['name'], startsWith('Amina'));
    expect(pkg['conditions'], isA<List>(), reason: 'health records go when the guardian says so');
    expect(pkg.containsKey('incidents'), isFalse);
    // another parent cannot read it
    final (st2, _) = await call('GET', '/schools/$school/files/transfers/$t/package', token: signed['ben']!['access'] as String);
    expect(st2, 404);
    await pat.sync.close();
  });
}
