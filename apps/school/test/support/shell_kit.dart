// The whole school shell in a test: a session on a temporary folder, one school per role (each its own in-memory copy), and
// the rows and grants that make a person a head, a bursar, a teacher, a guardian...
import 'dart:convert';
import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart' show TokenStore, toastHost;
import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/ui/filters.dart' show FilterState;
import 'package:eduxal_school/ui/kit.dart' show schoolTheme, forgetOpenDialogs;
import 'package:eduxal_school/ui/shell.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:shared_preferences/shared_preferences.dart';

import 'harness.dart' show idOf;

/// My id in every test school.
/// What a picture of the whole screen is taken of.
final shellBoundary = GlobalKey();

const myHex = '0a0a0a0a0a0a0a0a0a0a0a0a';

late Catalogue shellCat;
var _started = false;
var _schools = 0;

/// Once per test file: the session on a temporary folder, the catalogue and the schema.
Future<void> startShellTests(WidgetTester t) async {
  if (_started) return;
  _started = true;
  SharedPreferences.setMockInitialValues({});
  final raw = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
  shellCat = Catalogue.parse(raw);
  Schema.current = Schema.from(raw);
  final dir = Directory.systemTemp.createTempSync('shell_test');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (call) async => dir.path);
  // real files and real time: outside the test's fake clock
  await t.runAsync(() async {
    final tokens = await TokenStore.open('shell-kit');
    session = await Session.open(tokens);
  });
  session.user.putJson('account', {'id': myHex, 'name': 'Test Person'});
  await t.runAsync(loadRealFonts);
}

/// The app's own fonts (Inter, Plus Jakarta Sans), Lucide and the Material icons, so text is as wide as on a device and an icon is
/// its picture: with the stand-in font of tests every letter is a square and long lines overflow.
Future<void> loadRealFonts() async {
  Future<void> load(String family, List<String> paths) async {
    final l = FontLoader(family);
    var any = false;
    for (final p in paths) {
      final f = File(p);
      if (f.existsSync()) {
        l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
        any = true;
      }
    }
    if (any) await l.load();
  }

  final home = Platform.environment['HOME'] ?? '/root';
  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? '';
  await load('packages/eduxal_core/Inter', ['../../packages/eduxal_core/fonts/Inter.ttf']);
  await load('packages/eduxal_core/PlusJakartaSans', ['../../packages/eduxal_core/fonts/PlusJakartaSans.ttf']);
  await load('packages/lucide_icons_flutter/Lucide', ['$home/.pub-cache/hosted/pub.dev/lucide_icons_flutter-4.0.5/assets/lucide.ttf']);
  await load('packages/lucide_icons_flutter/Lucide300', ['$home/.pub-cache/hosted/pub.dev/lucide_icons_flutter-4.0.5/assets/build_font/LucideVariable-w300.ttf']);
  await load('MaterialIcons', ['$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
  await load('Roboto', ['$flutterRoot/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf']);
}

/// A school in its own memory with these lines of what I may do (table, action) and these things true of me.
SchoolSync makeSchool(String id, {bool owner = false, List<(String, String)> can = const [], Set<String> me = const {}, bool boarding = false}) {
  session.user.setSchools([
    for (final s in session.user.schools()) {'school': s['id'], 'name': s['name'], 'status': 1},
    {'school': id, 'name': 'Test School', 'status': 1},
  ]);
  final sync = session.school(id);
  final db = sync.db;
  final now = DateTime.now().millisecondsSinceEpoch;
  final mine = bytesOf(myHex);
  insertRow(db, 'users', {'id': mine, 'name': 'Test Person', 'phone': '+254700000001'});
  if (owner) insertRow(db, 'memberships', {'user': mine, 'owner': 1, 'status': 1, 'created': now});
  if (me.contains('staff') || me.contains('teacher')) insertRow(db, 'staff', {'user': mine, 'title': 'Teacher', 'status': 0, 'created': now, 'updated': now});
  if (boarding) insertRow(db, 'keeping', {'id': bytesOf(id), 'boarding': 1, 'loanmax': 3, 'loandays': 14, 'updated': now});
  // a school whose first download is done (otherwise the shell waits and says nothing of access that ends)
  session.user.putJson('sync:$id', {'seq': 1});
  session.user.putJson('ready:$id', {
    'owner': owner,
    'can': [for (final (t, a) in can) Grant(shellCat.table(t)!.id, shellCat.table(t)!.action(a)!.id, Scope.school, null, null, null).toJson()],
  });
  return sync;
}

/// The whole shell for a school at a size and text scale.
Future<void> pumpShell(WidgetTester t, String schoolId, {Size size = const Size(390, 844), double text = 1, String? start}) async {
  forgetOpenDialogs();
  t.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(RepaintBoundary(
    key: shellBoundary,
    child: MaterialApp(
    theme: schoolTheme(),
    debugShowCheckedModeBanner: false,
    builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)), child: toastHost(c, w)),
    home: SchoolShell(schoolId: schoolId, initialSection: start),
  )));
  await t.pump(const Duration(milliseconds: 600));
  await t.pump(const Duration(milliseconds: 600));
}

/// The system Back button; true when the app handled it (something went away).
Future<bool> systemBack(WidgetTester t) async {
  final handled = await t.binding.handlePopRoute();
  await t.pump(const Duration(milliseconds: 600));
  await t.pump(const Duration(milliseconds: 600));
  return handled;
}



// ---------- the people the tests are ----------

/// One kind of person: what the school says they may do, what is true of them, and what they must get.
class Who {
  const Who(this.name, {this.owner = false, this.can = const [], this.me = const {}, this.boarding = false, required this.dests, this.people = const [], this.admin = const [], this.finance = const [], this.academics = const [], this.settings = const []});
  final String name;
  final bool owner;
  final List<(String, String)> can;

  /// What is true of me: staff, teacher (teaches a class), guardian, student.
  final Set<String> me;
  final bool boarding;

  /// What they must get, exactly: the destinations (in order), the tabs of People, of Administration, of Finance, and the
  /// sections of a term.
  final List<String> dests;
  final List<String> people;
  final List<String> admin;
  final List<String> finance;
  final List<String> academics;

  /// The parts of Settings they get.
  final List<String> settings;
}

const _pay = [('payslips', 'mine'), ('advances', 'request')];
const _ask = [('purchases', 'create')];

/// The twelve kinds of person every menu is checked for.
const whos = <Who>[
  Who('owner', owner: true, dests: ['people', 'academics', 'finance', 'notices', 'library', 'labs', 'kitchen', 'stores', 'equipment', 'admin', 'settings'], people: ['students', 'staff', 'guardians', 'departments', 'roles'], admin: ['health', 'discipline', 'history'], finance: ['dashboard', 'fees', 'payments', 'receipts', 'expenditure', 'budgets', 'accounting', 'bank', 'payroll', 'scholarships', 'procurement', 'reports', 'periods'], academics: ['grades', 'exams', 'timetable'], settings: ['school', 'academics', 'finance', 'idcards', 'records']),
  Who(
    'head',
    can: [
      ('students', 'list'), ('students', 'view'), ('staff', 'list'), ('staff', 'add'), ('memberships', 'invite'), ('roles', 'list'), ('roles', 'enable'), ('guardians', 'list'), ('guardians', 'contact'),
      ('departments', 'list'), ('departments', 'create'), ('terms', 'create'), ('timetables', 'publish'), ('notices', 'list'), ('notices', 'draft'), ('notices', 'pin'), ('audit', 'view'), ('keeping', 'boarding'),
    ],
    dests: ['people', 'academics', 'notices', 'admin', 'settings'],
    people: ['students', 'staff', 'guardians', 'departments', 'roles'],
    admin: ['history'],
    academics: ['grades', 'timetable'],
    settings: ['school', 'academics', 'records'],
  ),
  Who(
    'bursar',
    can: [
      ('structures', 'plan'), ('payments', 'cash'), ('invoices', 'list'), ('expenses', 'list'), ('expenses', 'post'), ('runs', 'list'), ('tallies', 'view'), ('purchases', 'list'), ('purchases', 'approve'),
      ('students', 'list'), ('students', 'view'), ('guardians', 'list'), ('guardians', 'contact'), ('settings', 'currency'), ..._pay,
    ],
    me: {'staff'},
    dests: ['people', 'finance', 'notices', 'settings'],
    people: ['students', 'guardians'],
    finance: ['dashboard', 'fees', 'expenditure', 'payroll', 'procurement', 'pay'],
    settings: ['finance'],
  ),
  Who('teacher', can: [('notices', 'list'), ('timetables', 'list'), ..._pay, ..._ask], me: {'staff', 'teacher'}, dests: ['classes', 'academics', 'finance', 'notices'], finance: ['pay', 'requests'], academics: ['grades']),
  Who('class teacher', can: [('notices', 'list'), ('students', 'list'), ('students', 'view'), ('guardians', 'list'), ('guardians', 'contact')], me: {'staff', 'teacher'}, dests: ['classes', 'people', 'academics', 'notices'], people: ['students', 'guardians'], academics: ['grades']),
  Who('librarian', can: [('books', 'list'), ('books', 'add'), ('keeping', 'library')], dests: ['notices', 'library', 'settings'], settings: ['records']),
  Who('cook', can: [('menus', 'list'), ('menus', 'set')], dests: ['notices', 'kitchen']),
  Who('matron', can: [('houses', 'list'), ('houses', 'add')], boarding: true, dests: ['notices', 'boarding']),
  Who('lab person', can: [('labs', 'list'), ('labs', 'add')], dests: ['notices', 'labs']),
  Who('plain staff', can: [..._pay, ..._ask], me: {'staff'}, dests: ['finance', 'notices'], finance: ['pay', 'requests']),
  Who('guardian', me: {'guardian'}, dests: ['children', 'notices']),
  Who('student', me: {'student'}, dests: ['children', 'notices']),
];

/// A school for one of them, set up as the school would be: their rows, their lines, and (when `full`) a school with plenty in it.
SchoolSync schoolOf(Who w, {bool full = false, bool published = false}) {
  // each school its own: the session keeps every school it has been asked for
  final id = (++_schools).toRadixString(16).padLeft(4, '0') * 6;
  final sync = makeSchool(id, owner: w.owner, can: w.can, me: w.me, boarding: w.boarding);
  final db = sync.db;
  final now = DateTime.now().millisecondsSinceEpoch;
  final mine = bytesOf(myHex);
  // a class with a teacher, so teaching makes Classes and Grades
  if (w.me.contains('teacher') || full) {
    insertRow(db, 'grades', {'id': idOf(10), 'name': 'Grade 7', 'position': 7});
    insertRow(db, 'streams', {'id': idOf(11), 'name': 'Blue', 'grade': idOf(10), 'year': DateTime.now().year});
    insertRow(db, 'subjects', {'id': idOf(12), 'grade': idOf(10), 'name': 'Mathematics'});
    insertRow(db, 'allocations', {'id': idOf(13), 'stream': idOf(11), 'subject': idOf(12), 'teacher': w.me.contains('teacher') ? mine : idOf(90), 'weekly': 5});
  }
  if (w.me.contains('guardian')) {
    insertRow(db, 'students', {'id': idOf(20), 'name': 'Amina Otieno', 'number': 1, 'status': 0, 'created': now, 'updated': now});
    insertRow(db, 'guardians', {'student': idOf(20), 'user': mine});
  }
  if (w.me.contains('student')) insertRow(db, 'students', {'id': idOf(20), 'name': 'Test Person', 'number': 1, 'status': 0, 'user': mine, 'created': now, 'updated': now});
  if (published) {
    insertRow(db, 'terms', {'id': idOf(30), 'year': DateTime.now().year, 'number': 1, 'name': 'Term 1', 'starts': now - 30 * 86400000, 'ends': now + 60 * 86400000});
    insertRow(db, 'timetables', {'id': idOf(31), 'name': 'Term 1 timetable', 'term': idOf(30), 'status': 1, 'created': now, 'updated': now});
    insertRow(db, 'grades', {'id': idOf(10), 'name': 'Grade 7', 'position': 7});
    insertRow(db, 'streams', {'id': idOf(11), 'name': 'Blue', 'grade': idOf(10), 'year': DateTime.now().year});
    insertRow(db, 'subjects', {'id': idOf(12), 'grade': idOf(10), 'name': 'Mathematics'});
    insertRow(db, 'allocations', {'id': idOf(13), 'stream': idOf(11), 'subject': idOf(12), 'teacher': idOf(90), 'weekly': 5});
    insertRow(db, 'slots', {'id': idOf(32), 'timetable': idOf(31), 'allocation': idOf(13)});
  }
  if (full) fillSchool(db, now);
  db.touch({'users', 'memberships', 'staff', 'students', 'guardians', 'allocations', 'streams', 'timetables', 'slots', 'terms', 'keeping', '_ready'});
  return sync;
}

/// A school with plenty in it: terms, a class, students, guardians, staff, a department, roles and who holds them, notices, a
/// visit and an incident in each term, an invite waiting.
void fillSchool(Db db, int now) {
  const day = 86400000;
  final year = DateTime.now().year;
  insertRow(db, 'terms', {'id': idOf(40), 'year': year - 1, 'number': 3, 'name': 'Term 3 last year', 'starts': now - 400 * day, 'ends': now - 300 * day});
  insertRow(db, 'terms', {'id': idOf(41), 'year': year, 'number': 1, 'name': 'Term 1', 'starts': now - 200 * day, 'ends': now - 120 * day});
  insertRow(db, 'terms', {'id': idOf(42), 'year': year, 'number': 2, 'name': 'Term 2', 'starts': now - 30 * day, 'ends': now + 60 * day});
  insertRow(db, 'grades', {'id': idOf(10), 'name': 'Grade 7', 'position': 7});
  insertRow(db, 'streams', {'id': idOf(11), 'name': 'Blue', 'grade': idOf(10), 'year': year});
  for (var i = 0; i < 6; i++) {
    insertRow(db, 'students', {'id': idOf(100 + i), 'name': 'Student ${i + 1}', 'number': i + 1, 'status': 0, 'created': now, 'updated': now});
    insertRow(db, 'placements', {'student': idOf(100 + i), 'stream': idOf(11), 'since': now});
  }
  for (var i = 0; i < 3; i++) {
    insertRow(db, 'users', {'id': idOf(120 + i), 'name': 'Guardian ${i + 1}', 'phone': '+25471000000$i'});
    insertRow(db, 'guardians', {'student': idOf(100 + i), 'user': idOf(120 + i)});
    if (i == 0) insertRow(db, 'memberships', {'user': idOf(120), 'status': 1, 'created': now});
  }
  insertRow(db, 'guardians', {'student': idOf(103), 'user': idOf(120)});
  for (var i = 0; i < 3; i++) {
    insertRow(db, 'users', {'id': idOf(130 + i), 'name': 'Teacher ${i + 1}', 'phone': '+25472000000$i'});
    insertRow(db, 'staff', {'user': idOf(130 + i), 'title': i == 2 ? 'Cook' : 'Teacher', 'status': 0, 'created': now, 'updated': now});
    insertRow(db, 'memberships', {'user': idOf(130 + i), 'status': 1, 'created': now});
    if (i < 2) insertRow(db, 'teachers', {'user': idOf(130 + i), 'license': 'TSC$i'});
  }
  insertRow(db, 'users', {'id': idOf(140), 'name': 'Invited Person', 'phone': '+254730000000'});
  insertRow(db, 'memberships', {'user': idOf(140), 'status': 0, 'created': now});
  insertRow(db, 'departments', {'id': idOf(150), 'name': 'Sciences'});
  insertRow(db, 'roles', {'id': idOf(160), 'name': 'Bursar', 'enabled': 1, 'locked': 0, 'source': 0, 'created': now});
  insertRow(db, 'roles', {'id': idOf(161), 'name': 'Class teacher', 'enabled': 1, 'locked': 0, 'source': 0, 'created': now});
  insertRow(db, 'permissions', {'role': idOf(160), 'resource': 40, 'action': 0, 'created': now});
  insertRow(db, 'relations', {'role': idOf(160), 'resource': 0, 'object': idOf(0), 'kind': 0, 'holder': idOf(130), 'created': now});
  insertRow(db, 'relations', {'role': idOf(161), 'resource': 0, 'object': idOf(0), 'kind': 0, 'holder': idOf(131), 'expires': now + 5 * day, 'created': now});
  insertRow(db, 'relations', {'role': idOf(161), 'resource': 0, 'object': idOf(0), 'kind': 1, 'holder': idOf(150), 'created': now});
  insertRow(db, 'notices', {'id': idOf(170), 'title': 'Sports day', 'body': 'Friday', 'audience': 0, 'pinned': 1, 'published': now - day, 'staff': idOf(130), 'created': now, 'updated': now});
  insertRow(db, 'notices', {'id': idOf(171), 'title': 'A draft', 'body': 'Later', 'audience': 0, 'staff': idOf(130), 'created': now, 'updated': now});
  for (final (n, at) in [(0, now - 350 * day), (1, now - 150 * day), (2, now - 5 * day)]) {
    insertRow(db, 'visits', {'id': idOf(180 + n), 'student': idOf(100 + n), 'time': at, 'complaint': 'Headache $n', 'outcome': 0, 'staff': idOf(130)});
    insertRow(db, 'incidents', {'id': idOf(190 + n), 'event': idOf(190 + n), 'student': idOf(100 + n), 'description': 'Incident $n', 'kind': 0, 'status': 0, 'created': at, 'staff': idOf(130), 'action': n == 2 ? null : 0});
  }
  db.touch({'terms', 'grades', 'streams', 'students', 'placements', 'users', 'guardians', 'memberships', 'staff', 'teachers', 'departments', 'roles', 'permissions', 'relations', 'notices', 'visits', 'incidents'});
}

/// What this person may do, worked out from the school's rows as the app does (`can` overrides the lines they hold).
class Access0 {
  static Access of(Db db, Who w, {List<(String, String)>? can}) => Access.compute(db, myHex, shellCat, {
    'owner': w.owner,
    'can': [for (final (t, a) in can ?? w.can) Grant(shellCat.table(t)!.id, shellCat.table(t)!.action(a)!.id, Scope.school, null, null, null).toJson()],
  }, false, true, false);
}

/// Inserts a row (the columns the test does not give are filled in), leaving it alone when it is already there.
void insertRow(Db db, String table, Map<String, Object?> row) {
  final all = <String, Object?>{};
  for (final c in db.select('PRAGMA table_info("$table")')) {
    final n = c['name'] as String;
    if (row.containsKey(n)) {
      all[n] = row[n];
    } else if (c['notnull'] == 1 && c['dflt_value'] == null) {
      final t = (c['type'] as String).toUpperCase();
      all[n] = t.contains('BLOB') ? idOf(0) : t.contains('TEXT') ? '' : 0;
    }
  }
  db.execute('INSERT OR IGNORE INTO "$table" (${all.keys.map((k) => '"$k"').join(',')}) VALUES (${all.keys.map((_) => '?').join(',')})', all.values.toList());
}

/// A test of the shell: the session is started for it, and when it is over the shell is taken down and the clock run on, so no
/// timer of a page (a toast, a retry) is left running.
void shellTest(String name, Future<void> Function(WidgetTester t) body) => testWidgets(name, (t) async {
  // what a list's filters held in an earlier test is forgotten
  FilterState.forgetAll();
  await startShellTests(t);
  await body(t);
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 30));
});

/// With SHOTS set to a folder, writes the screen as a picture (for looking at; never committed).
Future<void> snap(WidgetTester t, String name) async {
  final dir = Platform.environment['SHOTS'];
  if (dir == null) return;
  await t.runAsync(() async {
    final b = shellBoundary.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 1);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(dir).createSync(recursive: true);
    File('$dir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}
