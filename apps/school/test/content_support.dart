// Shared set-up for the lesson, question, comment and own question tests: a school on this device with a Maths subject, one topic
// with lessons, a store that needs no files or network, and the people (a teacher, a head, a student) with the rights the school
// gives them. The pictures written when OUT is set are looked at, not kept in the repository.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:eduxal_core/content.dart';
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/ui/kit.dart' show schoolTheme;
import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/data/user_store.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:shared_preferences/shared_preferences.dart';

Uint8List id(int n) => Uint8List.fromList([for (var i = 0; i < 12; i++) i == 11 ? n : 0]);
String hex(int n) => hexOf(id(n));
final me = hex(1);
const mathsSubject = 11, topicId = 12, lessonA = 13, lessonB = 14, lessonGone = 15, versionA = 30, versionB = 31, otherUser = 2;
final now = DateTime.now().millisecondsSinceEpoch;

late Map<String, dynamic> raw;

void ins(Db db, String table, Map<String, Object?> row) {
  final all = <String, Object?>{};
  for (final c in db.select('PRAGMA table_info("$table")')) {
    final n = c['name'] as String;
    if (row.containsKey(n)) {
      all[n] = row[n];
    } else if (c['notnull'] == 1 && c['dflt_value'] == null) {
      final t = (c['type'] as String).toUpperCase();
      all[n] = t.contains('BLOB') ? id(0) : (t.contains('TEXT') ? '' : 0);
    }
  }
  db.execute('INSERT INTO "$table" (${all.keys.map((k) => '"$k"').join(',')}) VALUES (${all.keys.map((_) => '?').join(',')})', all.values.toList());
}

/// What a person may do: (table, actions) school wide; [author] marks actions held only for what they wrote.
List<Map<String, Object?>> grantsFor(Map<String, List<String>> want, {Map<String, List<String>> author = const {}}) {
  final out = <Map<String, Object?>>[];
  for (final r in raw['resources'] as List) {
    for (final (map, guard) in [(want, null), (author, 4)]) {
      final w = map[r['name']];
      if (w == null) continue;
      for (final a in r['actions'] as List) {
        if (w.contains(a['key'])) out.add({'r': r['n'], 'a': a['n'], 's': 0, 'o': null, 'g': guard, 'u': null});
      }
    }
  }
  return out;
}

/// A teacher: may use and add the school's own questions, send comments; may change only their own questions.
final teacherCan = <String, List<String>>{
  'comments': ['list', 'view', 'send'],
  'own_questions': ['list', 'view', 'add', 'use'],
  'homeworks': ['set'],
  'assessments': ['create'],
};
final teacherOwn = <String, List<String>>{
  'own_questions': ['edit', 'archive', 'restore', 'delete'],
};

/// A head of department: may change every school question.
final headCan = <String, List<String>>{
  ...teacherCan,
  'own_questions': ['list', 'view', 'add', 'use', 'edit', 'archive', 'restore', 'delete'],
};

class FakeStore extends ContentStore {
  FakeStore(super.school);
  static final topics = <String, TopicContent>{};
  static final versions = <String, Json>{};
  static final kept = <String, Json>{};
  static final media_ = <String, Uint8List>{};
  static final flags = <String>{};

  /// '{id}/{version}' of lessons the AI checked (what the topic lists kept on this device say).
  static final aiChecked = <String>{};
  static void reset() {
    aiChecked.clear();
    topics.clear();
    versions.clear();
    kept.clear();
    media_.clear();
    flags.clear();
  }

  @override
  Future<TopicContent> topic(String topic) async => topics[topic] ?? TopicContent.empty;
  @override
  Future<Question> question(String id, String version) async => Question.of(await questionJson(id, version));
  @override
  Future<Json> questionJson(String id, String version) async => versions['$id/$version'] ?? (throw StateError('not on this device'));
  @override
  Future<Lesson> lesson(String id, String version) async => Lesson.of(versions['$id/$version'] ?? {'title': 'A lesson', 'blocks': [{'type': 'text', 'text': 'Words of the lesson'}]});
  @override
  Future<void> keep(String lesson, String version) async {}
  @override
  Future<Uint8List?> media(String lesson, String media) async => media_[media];
  @override
  Future<void> keepMedia(String media, Uint8List bytes) async => media_[media] = bytes;
  @override
  Future<void> keepOwn(String id, String version, Json body) async {
    kept['$id/$version'] = body;
    versions['$id/$version'] = body;
  }

  @override
  Future<bool> isUnreviewed(String question) async => flags.contains(question);
  @override
  Future<bool> isCheckedByAi(String id, String version) async => aiChecked.contains('$id/$version');
}

/// A body in the content format: one part, [marks] marks, a rubric that adds up.
Json body(String stem, {int marks = 3, String? answer = 'three quarters', List<String> mistakes = const []}) => {
  'stem': stem,
  'parts': [
    {
      'text': 'Work it out',
      'marks': marks,
      'answer': ?answer,
      'rubric': [
        {'marks': 1, 'point': 'a common denominator'},
        {
          'marks': marks - 1,
          'point': 'the sum is three quarters',
          'accept': ['0.75'],
        },
      ],
      if (mistakes.isNotEmpty) 'mistakes': mistakes,
    },
  ],
};

/// A school on this device. [test] makes it a Test school; [can] and [author] are the teacher's rights.
Future<SchoolCtx> contentSchool({
  bool test = false,
  bool owner = false,
  Map<String, List<String>> can = const {},
  Map<String, List<String>> author = const {},
  bool withContent = true,
  bool teaches = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  raw = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
  Schema.current = Schema.from(raw);
  final cat = Catalogue.parse(raw);
  final tokens = await TokenStore.open('content${owner ? 'o' : 'p'}${can.length}');
  final sync = SchoolSync.memory('aa' * 12, tokens, UserStore(Db.memory()));
  final db = sync.db;
  if (teaches) {
    ins(db, 'streams', {'id': id(20), 'grade': id(10), 'name': 'Blue', 'year': DateTime.now().year});
    ins(db, 'allocations', {'id': id(21), 'stream': id(20), 'subject': id(mathsSubject), 'teacher': bytesOf(me), 'weekly': 4, 'doubles': 0});
  }
  final access = Access.compute(db, me, cat, {'owner': owner, 'can': grantsFor(can, author: author)}, false, true, test);
  ins(db, 'users', {'id': bytesOf(me), 'name': 'Tina Teacher', 'phone': '+254700000001'});
  ins(db, 'users', {'id': id(otherUser), 'name': 'Carl Colleague', 'phone': '+254700000002'});
  ins(db, 'grades', {'id': id(10), 'name': 'Grade 7', 'position': 7});
  ins(db, 'subjects', {'id': id(mathsSubject), 'grade': id(10), 'name': 'Mathematics'});
  ins(db, 'topics', {'id': id(topicId), 'subject': id(mathsSubject), 'name': 'Fractions', 'position': 1});
  if (withContent) {
    ins(db, 'lessons', {'id': id(lessonA), 'topic': id(topicId), 'name': 'Adding fractions', 'minutes': 40, 'position': 1, 'content': id(versionA), 'unreviewed': 0});
    ins(db, 'lessons', {'id': id(lessonB), 'topic': id(topicId), 'name': 'Subtracting fractions', 'minutes': 40, 'position': 2, 'content': id(versionB), 'unreviewed': 1});
    ins(db, 'lessons', {'id': id(lessonGone), 'topic': id(topicId), 'name': 'Gone after Test', 'minutes': 40, 'position': 3, 'unreviewed': 0});
  }
  db.touch({'users', 'grades', 'subjects', 'topics', 'lessons'});
  contentStoreOf = FakeStore.new;
  return SchoolCtx(id: 'aa' * 12, name: 'Test school', sync: sync, access: access, currency: 'KES', openSection: (_) {});
}

/// The topic list the school gives: lessons A (reviewed) and B (not), questions Q1 (reviewed) and Q2 (not).
void fillTopic({bool test = false, List<Published> extra = const []}) {
  FakeStore.reset();
  FakeStore.versions['${hex(lessonA)}/${hex(versionA)}'] = {'title': 'Adding fractions', 'blocks': [{'type': 'text', 'text': 'Add the tops.'}]};
  FakeStore.versions['${hex(lessonB)}/${hex(versionB)}'] = {'title': 'Subtracting fractions', 'blocks': [{'type': 'text', 'text': 'Take the tops away.'}]};
  FakeStore.versions['${hex(40)}/${hex(50)}'] = body('Approved question');
  FakeStore.versions['${hex(41)}/${hex(51)}'] = body('Question nobody reviewed');
  FakeStore.topics[hex(topicId)] = TopicContent(
    [
      Published(id: hex(lessonA), version: hex(versionA), name: 'Adding fractions', position: 1),
      Published(id: hex(lessonB), version: hex(versionB), name: 'Subtracting fractions', position: 2, unreviewed: test),
    ],
    [
      Published(id: hex(40), version: hex(50), lesson: hex(lessonA), kind: 2, marks: 3, difficulty: 1),
      Published(id: hex(41), version: hex(51), lesson: hex(lessonA), kind: 2, marks: 3, difficulty: 1, unreviewed: test),
      ...extra,
    ],
    test: test,
  );
}

/// The actions waiting to be sent: (resource, action, the message's text form).
List<(String, String, String)> queued(SchoolCtx s) => [
  for (final c in s.db.select('SELECT "values" FROM changes ORDER BY created'))
    () {
      final v = jsonDecode(c['values'] as String) as Map;
      return ('${v['resource']}', '${v['name']}', base64.decode(v['args'] as String).toString());
    }(),
];

/// The arguments of the last queued action of this kind, decoded.
T lastAction<T>(SchoolCtx s, String resource, String name, T Function(List<int>) parse) {
  for (final c in s.db.select('SELECT "values" FROM changes ORDER BY created DESC')) {
    final v = jsonDecode(c['values'] as String) as Map;
    if (v['resource'] == resource && v['name'] == name) return parse(base64.decode(v['args'] as String));
  }
  throw StateError('no $resource.$name queued');
}

const phone = Size(390, 844), desk = Size(1280, 800);
final outDir = Platform.environment['SHOTS'];
bool _fonts = false;

/// Real fonts for the pictures (the tests draw boxes otherwise).
Future<void> loadFonts() async {
  if (_fonts) return;
  _fonts = true;
  for (final (family, path) in [
    ('packages/eduxal_core/Inter', 'packages/eduxal_core/fonts/Inter.ttf'),
    ('packages/eduxal_core/PlusJakartaSans', 'packages/eduxal_core/fonts/PlusJakartaSans.ttf'),
  ]) {
    final l = FontLoader(family)..addFont(rootBundle.load(path));
    await l.load();
  }
}

/// Shows a page at a size, fails on overflow, and writes a PNG when SHOTS is set.
Future<GlobalKey> show(WidgetTester t, SchoolCtx s, Widget page, {Size size = phone, String? shot, bool strict = true}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final key = GlobalKey();
  await t.pumpWidget(
    RepaintBoundary(
      key: key,
      child: School(ctx: s, child: MaterialApp(debugShowCheckedModeBanner: false, theme: schoolTheme(), home: page)),
    ),
  );
  await t.pumpAndSettle();
  if (strict) {
    expect(t.takeException(), isNull);
  } else {
    t.takeException();
  }
  if (shot != null) await snap(t, key, shot);
  return key;
}

Future<void> snap(WidgetTester t, GlobalKey key, String name) async {
  if (outDir == null) return;
  await t.runAsync(() async {
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 1);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(outDir!).createSync(recursive: true);
    File('$outDir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}
