// A class as its teacher prepares for it: what the next lessons are about, which topics most of the
// students find hard, and how each student is doing. The school chooses the topics from the marks; the
// teacher can choose another.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:eduxal_school/ui/icons.dart';
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'online_data.dart';
import 'practice.dart';

/// Mastery from which a topic counts as known (services src/derive.ts).
const _known = 60;

class TopicNeed {
  TopicNeed(this.id, this.name, this.marks, this.size);
  final String id;
  final String name;

  /// How well each student with marked work on it knows it, in percent.
  final List<int> marks;
  final int size;
  int get weak => marks.where((m) => m < _known).length;
  int? get average => marks.isEmpty ? null : (marks.reduce((a, b) => a + b) / marks.length).round();
  String get words => marks.isEmpty ? 'Nothing marked yet' : weak == 0 ? 'No one finds it hard' : '$weak of $size ${weak == 1 ? 'finds' : 'find'} it hard';
}

/// The topics of a class's subject, in order, with how its students do in each.
List<TopicNeed> needsOf(Db db, String stream) {
  final size = db.value('SELECT count(*) FROM placements WHERE stream = ? AND "left" IS NULL', [bytesOf(stream)]) as int;
  final marks = <String, List<int>>{};
  for (final p in db.select('SELECT p.item, p.mastery FROM progress p JOIN placements m ON m.student = p.student AND m.stream = ? AND m."left" IS NULL WHERE p.kind = 0', [bytesOf(stream)])) {
    marks.putIfAbsent(hexOf(p['item']), () => []).add((p['mastery'] as int?) ?? 0);
  }
  return [
    for (final t in db.select('SELECT t.id, t.name FROM topics t JOIN streams s ON s.subject = t.subject WHERE s.id = ? ORDER BY t.position', [bytesOf(stream)]))
      TopicNeed(hexOf(t['id']), (t['name'] as String?) ?? '', marks[hexOf(t['id'])] ?? const [], size),
  ];
}

class ClassPage extends StatelessWidget {
  const ClassPage({super.key, required this.stream});
  final String stream;
  @override
  Widget build(BuildContext context) => SchoolWatch<({String name, Subject subject, List<Lesson> coming, List<TopicNeed> topics, List<({String id, String name, int? average, List<Task> tasks})> students})>(
    tables: {...onlineTables, ...taskTables},
    query: (db, s) {
      final st = db.first('SELECT name, subject FROM streams WHERE id = ?', [bytesOf(stream)]);
      final topics = needsOf(db, stream);
      return (
        name: (st?['name'] as String?) ?? 'Class',
        subject: subjectOf(db, st?['subject']),
        coming: lessonsOf(db, where: 'm.stream = ?', args: [bytesOf(stream)], limit: 5),
        topics: topics,
        students: [
          for (final p in db.select('SELECT s.id, s.name FROM placements p JOIN students s ON s.id = p.student WHERE p.stream = ? AND p."left" IS NULL ORDER BY s.name', [bytesOf(stream)]))
            (
              id: hexOf(p['id']),
              name: (p['name'] as String?) ?? '',
              average: (db.value('SELECT avg(p.mastery) FROM progress p JOIN topics t ON t.id = p.item WHERE p.student = ? AND t.subject = ?', [p['id'], st?['subject']]) as num?)?.round(),
              tasks: [for (final t in tasksOf(db, hexOf(p['id']), limit: 20)) if (t.subject.id == hexOf(st?['subject'])) t],
            ),
        ],
      );
    },
    builder: (context, v) {
      final weak = v.topics.where((t) => t.weak * 2 > t.size).toList();
      final behind = v.students.where((p) => (p.average ?? 100) < _known).length;
      final open = v.students.where((p) => p.tasks.any((t) => t.todo)).length;
      final unchosen = v.coming.where((l) => l.topic.isEmpty).length;
      final marked = v.students.where((p) => p.average != null).toList();
      final mean = marked.isEmpty ? null : (marked.fold<int>(0, (n, p) => n + p.average!) / marked.length).round();
      return DetailPage(
        kind: 'Class',
        hero: DetailHero(leading: HeroIcon(LucideIcons.users), title: v.name, subtitle: '${v.subject.name} · ${plural(v.students.length, 'student')}', closeRoom: false),
        attention: [
          if (weak.isNotEmpty) (text: weak.length == 1 ? 'Most students find ${weak.first.name} hard' : 'Most students find ${weak.length} topics hard', tone: Tone.wait),
          if (unchosen > 0) (text: unchosen == 1 ? '1 coming lesson has no topic yet' : '$unchosen coming lessons have no topic yet', tone: Tone.wait),
        ],
        facts: [
          KeyFact('Class average', mean == null ? 'None yet' : '$mean%', tone: mean != null && mean < _known ? Tone.wait : null),
          KeyFact('Finding it hard', '$behind of ${v.students.length}', tone: behind > 0 ? Tone.wait : null),
          KeyFact('Next lesson', v.coming.isEmpty ? 'None' : whenWords(v.coming.first.starts)),
          KeyFact('Work not handed in', '$open', tone: open > 0 ? Tone.wait : null),
        ],
        children: [
          Group(
            title: 'Coming lessons',
            count: v.coming.length,
            empty: 'No lessons booked yet.',
            children: [
              for (final l in v.coming)
                Item(
                  icon: LucideIcons.video,
                  title: l.topic.isEmpty ? 'Chosen nearer the day' : l.topic,
                  meta: whenWords(l.starts),
                  trailing: IconButton(tooltip: 'Choose the topic', onPressed: () => chooseTopic(context, l), icon: const Icon(LucideIcons.pencil, size: 18, color: kMuted)),
                ),
            ],
          ),
          Group(
            title: 'Students',
            count: v.students.length,
            empty: 'No students in this class yet.',
            children: [
              for (final p in v.students)
                Item(
                  icon: Icons.person_outline,
                  leading: Face(p.name),
                  title: p.name,
                  meta: _doing(p.tasks),
                  right: p.average == null ? null : '${p.average}%',
                  rightTint: (p.average ?? 100) < _known ? Tint.amber : Tint.teal,
                  onTap: () => go(context, TasksPage(student: p.id)),
                ),
            ],
          ),
          Group(
            title: 'Topics',
            count: v.topics.length,
            children: [for (final t in v.topics) Item(icon: LucideIcons.bookOpen, tint: t.weak * 2 > t.size ? Tint.amber : Tint.ink, title: t.name, meta: t.words, right: t.average == null ? null : '${t.average}%')],
          ),
        ],
      );
    },
  );

  static String _doing(List<Task> tasks) {
    final last = tasks.where((t) => t.status == TaskStatus.marked).firstOrNull, open = tasks.where((t) => t.todo).firstOrNull;
    return [if (open != null) '${open.kind == 0 ? 'Starting test' : 'Practice'} not handed in', if (last != null) 'last ${last.score} of ${last.marks}'].join(' · ');
  }
}

/// Another topic for one lesson than the one the school chose.
Future<void> chooseTopic(BuildContext context, Lesson l) async {
  final s = School.of(context), needs = needsOf(s.db, l.stream);
  if (needs.isEmpty) return toast('${l.subject.name} has no topics yet.');
  final t = await pickOne<TopicNeed>(context, title: 'Topic for ${whenWords(l.starts)}', options: [for (final t in needs) (t, t.name, t.words)]);
  if (t == null) return;
  final id = bytesOf(l.id), item = bytesOf(t.id);
  s.sync.act(
    'meetings',
    'topic',
    MeetingsTopic(id: id, item: item, kind: Int64.ZERO),
    what: 'Teach ${t.name}, ${whenWords(l.starts)}',
    local: (x) => x.put('meetings', {'id': id, 'item': item, 'kind': 0, 'picked': 1}),
  );
  done('${t.name} it is.', offline: !s.sync.online);
}
