import 'package:eduxal_core/content.dart';
import 'package:eduxal_school/content/compose.dart';
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/data/answers.dart';
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:flutter_test/flutter_test.dart';

String id(int n) => n.toRadixString(16).padLeft(24, '0');

class _Bank extends ContentStore {
  _Bank() : super('school');
  @override
  Future<TopicContent> topic(String topic) async => TopicContent([], [for (var i = 0; i < 12; i++) Published(id: id(100 + i), version: id(200 + i), lesson: id(9), marks: 1, difficulty: 1)]);
  @override
  Future<Question> question(String id, String version) async => Question.of({
    'stem': 'Question $id',
    'parts': [
      {'marks': 1, 'answer': 'x', 'rubric': [{'marks': 1, 'point': 'x'}], 'space': []},
    ],
  });
}

void main() {
  final now = DateTime.now(), student = id(1);
  late Db db;
  var item = 1000;
  void answer(int q, int? manner, int hours) => db.execute('INSERT INTO answers VALUES (?, ?, ?, ?, ?)', [
    bytesOf(student), bytesOf(id(item++)), bytesOf(id(q)), manner, now.subtract(Duration(hours: hours)).millisecondsSinceEpoch,
  ]);
  setUp(() {
    db = Db.memory();
    db.execute('CREATE TABLE answers (student BLOB, item BLOB, question BLOB, manner INTEGER, updated INTEGER)');
    db.execute('CREATE TABLE progress (student BLOB, item BLOB, mastery INTEGER)');
    db.execute('CREATE TABLE topics (id BLOB, subject BLOB)');
  });

  test('unconfident answers come back a day later, the longest ago first', () {
    answer(100, 1, 90);
    answer(101, 3, 50);
    answer(102, 4, 80);
    answer(103, 2, 5);
    answer(104, null, 70);
    expect(toRedo(db, student), [id(102), id(101)]);
    answer(102, 1, 40);
    expect(toRedo(db, student), [id(101)], reason: 'a confident answer settles it');
  });

  test('a paper has one of them among new questions', () async {
    for (var q = 100; q < 104; q++) {
      answer(q, 3, 100 - q ~/ 10);
    }
    Future<List<String>> paper(int count) async => (await composePapers(
      db: db, store: _Bank(), item: id(5), subject: id(6), topics: [id(7)], students: [Pick(student, 'Amina', '1', 'Blue')], marks: count,
    )).single.questions.map((q) => q.id).toList();
    final five = await paper(5);
    expect(five.length, 5);
    expect(five.toSet().length, 5);
    expect(five.where((q) => int.parse(q, radix: 16) < 104).length, 1);
    expect((await paper(2)).where((q) => int.parse(q, radix: 16) < 104), isEmpty, reason: 'a very short paper is all new');
  });
}
