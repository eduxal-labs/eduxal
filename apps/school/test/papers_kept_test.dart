// The papers of a piece of work are kept on the device: opened at once the next time (also offline), made again only when something that changes the page
// changed, limited in space, written whole or not at all, and removed at sign out, when the school is left, and when the person may no longer see them.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/content.dart';
import 'package:eduxal_school/content/kept_papers.dart';
import 'package:eduxal_school/content/pins.dart';
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/classes_data.dart' show workById;
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/work/papers_preview.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/class_school.dart';
import 'support/shell_kit.dart' show pumpShell, schoolOf, shellTest, startShellTests, whos;

final q = hexOf(cid(300)), v1 = hexOf(cid(301)), v2 = hexOf(cid(302)), lesson = hexOf(cid(32)), item = hexOf(cid(70));
const grants = [('assessments', 'list'), ('assessments', 'view'), ('results', 'view'), ('results', 'scan'), ('results', 'pin'), ('results', 'pages'), ('results', 'repin')];

/// A bank that counts what is fetched, and can be cut off (no internet).
class Bank extends ContentStore {
  Bank() : super('s');
  int fetched = 0;
  bool offline = false;
  @override
  Future<TopicContent> topic(String topic) async => TopicContent(const [], [Published(id: q, version: v1, lesson: lesson, marks: 4, difficulty: 1)]);
  @override
  Future<Question> question(String id, String version) async {
    if (offline) throw StateError('no network');
    fetched++;
    return Question.of({
      'stem': version == v2 ? 'Add 1/2 and 1/4, corrected' : 'Add 1/2 and 1/4',
      'parts': [
        {'text': 'Work it out', 'marks': 4, 'answer': '3/4', 'rubric': [{'marks': 4, 'point': 'three quarters'}]},
      ],
    });
  }

  @override
  Future<Uint8List?> media(String lesson, String media) async => null;
}

late Directory home;
late Bank bank;

Future<SchoolCtx> school({int students = 3, List<(String, String)> can = grants}) async {
  final s = await classSchool(role: 'teacher', grants: can, work: false, girls: students, boys: 0, history: false);
  final now = DateTime.now().millisecondsSinceEpoch;
  ins(s.db, 'lessons', {'id': cid(32), 'topic': cid(31), 'name': 'Adding fractions', 'position': 1});
  ins(s.db, 'assessments', {'id': cid(70), 'allocation': cid(40), 'item': cid(31), 'kind': 0, 'title': 'Fractions quiz', 'marks': 4, 'created': now, 'updated': now, 'shared': 1, 'accepted': now, 'list': jsonEncode([[q, v1, lesson]])});
  s.db.touch({'lessons', 'assessments'});
  s.sync.onlineNow.value = false;
  return s;
}

WorkSpec spec(SchoolCtx s) => workSpec(s, item)!;
void setList(SchoolCtx s, String v) {
  s.db.execute('UPDATE assessments SET list = ? WHERE id = ?', [jsonEncode([[q, v, lesson]]), cid(70)]);
  s.db.execute('DELETE FROM picks WHERE item = ?', [cid(70)]);
}

Uint8List fake(int n, [int size = 400]) => Uint8List.fromList([...'%PDF-1.4\n'.codeUnits, for (var i = 0; i < size; i++) (i + n) & 127]);
KeptNote note(String key, {String it = 'aa', int size = 409, PaperScope scope = PaperScope.whole}) => KeptNote(key: key, item: it, scope: scope, student: null, space: true, made: 1, bytes: size, pins: const {});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    home = Directory.systemTemp.createTempSync('kept');
    KeptPapers.folderFor = (_) => home;
    bank = Bank();
    contentStoreFor = (_) => bank;
  });
  tearDown(() {
    KeptPapers.folderFor = null;
    contentStoreFor = ContentStore.new;
    if (home.existsSync()) home.deleteSync(recursive: true);
  });

  group('the folder', () {
    test('a kept PDF opens as it was, and only whole', () async {
      final k = KeptPapers('s');
      final bytes = fake(1);
      expect(await k.keep(note('k1', size: bytes.length), bytes), isTrue);
      expect(await k.open('k1'), bytes);
      expect(await k.open('nothing'), isNull);
      // a PDF with no note, a note with no PDF, a PDF that is not whole, and leftovers of a write that stopped
      File('${home.path}/k2.pdf').writeAsBytesSync(fake(2));
      File('${home.path}/k3.json').writeAsStringSync(jsonEncode(note('k3').toJson()));
      await k.keep(note('k4', size: 500), fake(4, 391));
      File('${home.path}/k4.pdf').writeAsBytesSync(fake(4, 100));
      File('${home.path}/k5.pdf.tmp').writeAsBytesSync(fake(5));
      expect(await k.open('k2'), isNull);
      expect(await k.open('k3'), isNull);
      expect(await k.open('k4'), isNull, reason: 'its size is not what its note says');
      expect([for (final n in await k.list()) n.key], ['k1'], reason: 'what is not whole is taken away on the way');
      expect(home.listSync().map((f) => f.uri.pathSegments.last).toSet(), {'k1.pdf', 'k1.json'});
    });

    test('the space is limited: the oldest go first, the newest stays', () async {
      final k = KeptPapers('s');
      for (var i = 0; i < keptMaxFiles + 5; i++) {
        expect(await k.keep(note('f${i.toString().padLeft(3, '0')}', size: fake(i).length), fake(i)), isTrue);
        File('${home.path}/f${i.toString().padLeft(3, '0')}.pdf').setLastModifiedSync(DateTime.now().add(Duration(seconds: i)));
      }
      final left = [for (final n in await k.list()) n.key]..sort();
      expect(left.length, keptMaxFiles);
      expect(left.last, 'f${(keptMaxFiles + 4).toString().padLeft(3, '0')}');
      expect(left.contains('f000') || left.contains('f004'), isFalse, reason: 'the oldest were taken');
    });

    test('a folder that cannot be written is not counted on: nothing is kept, nothing fails', () async {
      final blocked = File('${home.path}/blocked')..writeAsStringSync('a file where the folder should be');
      final k = KeptPapers('s', folder: Directory('${blocked.path}/in'));
      expect(await k.keep(note('x', size: fake(1).length), fake(1)), isFalse);
      expect(await k.open('x'), isNull);
      expect(await k.list(), isEmpty);
    });

    test('a file too big for the folder is not kept', () async {
      final k = KeptPapers('s');
      expect(await k.keep(note('big', size: 1), Uint8List(keptMaxBytes)), isFalse);
    });
  });

  group('the key', () {
    Map<String, ({String name, String number, String klass, List<String> questions})> kids([String v = 'q/1']) => {'a': (name: 'Amina', number: '1', klass: '7 Blue', questions: [v])};
    String key({PaperScope scope = PaperScope.whole, bool space = true, String school = 'Sunrise', String logo = 'none', String title = 'Quiz', String? due, int? minutes, Map<String, ({String name, String number, String klass, List<String> questions})>? students}) =>
        paperKey(scope: scope, space: space, school: school, logo: logo, title: title, subject: 'Maths', item: 'i', due: due, minutes: minutes, students: students ?? kids());
    test('the same everything gives the same key; any change gives another', () {
      final base = key();
      expect(key(), base);
      for (final other in [
        key(space: false), key(scope: PaperScope.scheme), key(scope: PaperScope.student), key(school: 'Moonrise'), key(logo: 'abc'), key(title: 'Quiz 2'), key(due: 'Friday'), key(minutes: 30),
        key(students: kids('q/2')), key(students: {...kids(), 'b': (name: 'Brian', number: '2', klass: '7 Blue', questions: ['q/1'])}),
        key(students: {'a': (name: 'Amina Ali', number: '1', klass: '7 Blue', questions: ['q/1'])}),
      ]) {
        expect(other, isNot(base));
      }
      expect(key(students: {...kids(), 'b': (name: 'Brian', number: '2', klass: '7 Blue', questions: ['q/1'])}), key(students: {'b': (name: 'Brian', number: '2', klass: '7 Blue', questions: ['q/1']), ...kids()}), reason: 'the order of the students does not matter');
    });
  });

  group('making and keeping the papers', () {
    test('the second time it opens at once, also offline, and nothing is fetched or made', () async {
      final s = await school();
      final c = PaperChoices();
      final first = await makePapers(s, spec(s), c);
      expect(String.fromCharCodes(first.take(5)), '%PDF-');
      expect(c.fromKept.value, isFalse);
      expect(bank.fetched, greaterThan(0));
      expect((await KeptPapers(s.id).of(item)).length, 1);
      bank.fetched = 0;
      bank.offline = true;
      final again = await makePapers(s, spec(s), c);
      expect(again, first);
      expect(c.fromKept.value, isTrue);
      expect(bank.fetched, 0);
    });

    test('made again only when something that changes the page changed', () async {
      final s = await school();
      final c = PaperChoices();
      await makePapers(s, spec(s), c);
      final made = bank.fetched;
      Future<bool> again(void Function() change) async {
        change();
        bank.fetched = 0;
        await makePapers(s, spec(s), c);
        return bank.fetched > 0;
      }

      expect(await again(() => c.space = false), isTrue, reason: 'compact is another page');
      expect(await again(() => c.space = true), isFalse, reason: 'back: kept');
      expect(await again(() => s.db.execute('UPDATE assessments SET title = ?', ['Fractions quiz, second'])), isTrue, reason: 'the title');
      expect(await again(() => setList(s, v2)), isTrue, reason: 'a new VERSION of a question');
      expect(await again(() => s.db.execute('UPDATE students SET name = ? WHERE id = ?', ['Amina Ali', cid(100)])), isTrue, reason: 'a name');
      expect(await again(() => s.db.execute('UPDATE assessments SET minutes = 45')), isTrue, reason: 'the time given');
      expect(made, greaterThan(0));
      expect((await KeptPapers(s.id).of(item)).length, 6);
    });

    test('one student has a paper of their own; the whole class and the scheme are kept apart', () async {
      final s = await school();
      final c = PaperChoices();
      await makePapers(s, spec(s), c);
      c.scope = PaperScope.student;
      c.student = hexOf(cid(101));
      final one = await makePapers(s, spec(s), c);
      expect(c.fromKept.value, isFalse);
      final notes = await KeptPapers(s.id).of(item);
      expect(notes.map((n) => n.scope).toSet(), {PaperScope.whole, PaperScope.student});
      expect(notes.firstWhere((n) => n.scope == PaperScope.student).pins.keys, [hexOf(cid(101))]);
      expect(await makePapers(s, spec(s), c), one);
      expect(c.fromKept.value, isTrue);
    });

    test('the marking scheme is made and kept for who may see the answers, and for nobody else', () async {
      final s = await school();
      final c = PaperChoices(scope: PaperScope.scheme);
      expect(String.fromCharCodes((await makePapers(s, spec(s), c)).take(5)), '%PDF-');
      expect((await KeptPapers(s.id).of(item)).single.scope, PaperScope.scheme);
      // a teacher who may only look at the papers (no scanning, scoring, questions or editing) has no scheme
      for (final f in home.listSync()) {
        f.deleteSync();
      }
      final reader = await school(can: const [('assessments', 'list'), ('assessments', 'view'), ('results', 'view')]);
      expect(mayHaveScheme(reader, workById(reader.db, reader.access, item)!), isFalse);
      await expectLater(makePapers(reader, spec(reader), PaperChoices(scope: PaperScope.scheme)), throwsA(isA<StateError>()));
      expect(await KeptPapers(reader.id).of(item), isEmpty, reason: 'nothing was kept for them');
      // what was kept before the right ended goes
      KeptPapers(reader.id).keep(note('scheme', it: item, scope: PaperScope.scheme, size: fake(1).length), fake(1));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(await KeptPapers(reader.id).prune(reader), greaterThanOrEqualTo(1));
      expect((await KeptPapers(reader.id).of(item)).where((n) => n.scope == PaperScope.scheme), isEmpty);
    });

    test('work the person may no longer see: its papers go', () async {
      final s = await school();
      await makePapers(s, spec(s), PaperChoices());
      expect(await KeptPapers(s.id).of(item), hasLength(1));
      s.db.execute('UPDATE allocations SET teacher = ?', [cid(3)]);
      final gone = await school(can: const []);
      gone.db.execute('UPDATE allocations SET teacher = ?', [cid(3)]);
      expect(await KeptPapers(gone.id).prune(gone), 1);
      expect(await KeptPapers(gone.id).list(), isEmpty);
    });

    test('a kept copy that opens again tells the school its page counts when they were forgotten', () async {
      final s = await school();
      await makePapers(s, spec(s), PaperChoices());
      expect(s.db.count('SELECT count(*) FROM picks WHERE pages IS NULL'), 0);
      s.db.execute('UPDATE picks SET pages = NULL');
      final c = PaperChoices();
      await makePapers(s, spec(s), c);
      expect(c.fromKept.value, isTrue);
      expect(s.db.count('SELECT count(*) FROM picks WHERE pages IS NULL'), 0);
    });

    test('says that the papers should be printed again, and why, when a question changed since they were made', () async {
      final s = await school();
      await makePapers(s, spec(s), PaperChoices());
      expect(await reprintReasons(s, spec(s)), isEmpty);
      ins(s.db, 'own_questions', {'id': cid(300), 'lesson': cid(32), 'kind': 2, 'marks': 4, 'difficulty': 2, 'version': cid(302), 'status': 0, 'author': bytesOf(me), 'stem': 'Add 1/2 and 1/4, corrected', 'used': 0, 'created': 1, 'updated': 1});
      setList(s, v2);
      final why = await reprintReasons(s, spec(s));
      expect(why, hasLength(1));
      expect(why.single, contains('Add 1/2 and 1/4, corrected'));
      expect(why.single, contains('new version'));
      await makePapers(s, spec(s), PaperChoices());
      expect(await reprintReasons(s, spec(s)), isEmpty, reason: 'made again: nothing is said any more');
    });

    test('a class of sixty is made without holding the screen, with progress', () async {
      final s = await school(students: 60);
      final c = PaperChoices();
      final says = <String>[];
      c.progress.addListener(() => says.add(c.progress.value ?? ''));
      var ticks = 0;
      final timer = Stream.periodic(const Duration(milliseconds: 5)).listen((_) => ticks++);
      final watch = Stopwatch()..start();
      final pdf = await makePapers(s, spec(s), c);
      timer.cancel();
      expect(pdf.length, greaterThan(10000));
      expect(says.where((x) => x.startsWith('Making the papers')).length, greaterThan(10), reason: 'progress is told student by student');
      expect(says.last, '', reason: 'and ends');
      expect(ticks, greaterThan(watch.elapsedMilliseconds ~/ 40), reason: 'the event loop kept running while it was made (a timer ticked about as often as it should)');
      expect(await KeptPapers(s.id).of(item), hasLength(1));
      final again = Stopwatch()..start();
      await makePapers(s, spec(s), c);
      expect(c.fromKept.value, isTrue);
      expect(again.elapsedMilliseconds, lessThan(watch.elapsedMilliseconds), reason: 'kept: opens faster than it was made');
    });
  });

  shellTest('the school\'s shell takes kept papers away when the right to see them ends, by itself', (t) async {
    KeptPapers.folderFor = (_) => home;
    final sync = schoolOf(whos.firstWhere((w) => w.name == 'teacher'));
    Future<void> settle(bool Function() until) async {
      for (var i = 0; i < 40 && !until(); i++) {
        await t.pump(const Duration(milliseconds: 20));
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      }
    }

    await pumpShell(t, sync.id);
    await settle(() => false);
    // the marking scheme of work this person cannot see any more
    await t.runAsync(() => KeptPapers(sync.id).keep(note('old', scope: PaperScope.scheme, size: fake(1).length), fake(1)));
    expect(home.listSync(), hasLength(2));
    sync.db.touch({'permissions'});
    await settle(() => home.listSync().isEmpty);
    expect(home.listSync(), isEmpty);
  });

  testWidgets('signing out, leaving or resetting the school removes its kept papers and the questions kept for it', (t) async {
    await startShellTests(t);
    KeptPapers.folderFor = null;
    final id = 'bb' * 12;
    final dir = Directory('${session.dir}/papers/$id')..createSync(recursive: true);
    File('${dir.path}/k.pdf').writeAsBytesSync(fake(1));
    final content = Directory('${session.dir}/content/$id')..createSync(recursive: true);
    File('${content.path}/questions-x.json').writeAsStringSync('{}');
    final other = Directory('${session.dir}/papers/${'cc' * 12}')..createSync(recursive: true);
    File('${other.path}/k.pdf').writeAsBytesSync(fake(2));
    await t.runAsync(() => session.dropSchool(id));
    expect(dir.existsSync() || content.existsSync(), isFalse);
    expect(other.existsSync(), isTrue, reason: 'another school\'s papers are not touched');
  });
}
