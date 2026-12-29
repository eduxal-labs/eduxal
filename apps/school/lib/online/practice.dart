// Work a student does between lessons (services school/docs/protocol.md, "What is taught, and
// practice"): the starting test and practice. Options are tapped; anything else is written on paper
// and photographed, one picture per question. All of it works without internet: pictures wait on this
// device, and the work is handed in once they have arrived.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:eduxal_core/content.dart';
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:file_picker/file_picker.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../content/store.dart';
import '../content/unreviewed.dart';
import '../data/access.dart' show Scope;
import '../data/db.dart';
import '../data/ids.dart';
import '../env.dart';
import '../proto/actions.pb.dart';
import '../session.dart';
import '../sync/school.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'online_data.dart';

abstract final class TaskStatus {
  static const open = 0, handed = 1, marked = 2, failed = 3, making = 4, none = 5;
}

const taskTables = {'tasks', 'replies', 'results', 'answers', 'subjects', 'grades', 'topics', 'students', 'progress'};

class Task {
  Task(this.id, this.student, this.subject, this.kind, this.topic, this.status, this.marks, this.score, this.due, this.at, this.questions, this.answered);
  final String id;
  final String student;
  final Subject subject;

  /// 0 the starting test, 1 practice.
  final int kind;
  final String topic;
  final int status;
  final int marks;

  /// Null until it is marked.
  final int? score;
  final int? due;

  /// When it was handed in, or else made.
  final int at;
  final int questions;
  final int answered;

  bool get todo => status == TaskStatus.open || status == TaskStatus.failed;
  String get name => kind == 0
      ? 'Starting test'
      : topic.isEmpty
      ? 'Practice'
      : topic;
}

/// A student's tasks, those to do first, then the latest.
List<Task> tasksOf(Db db, String student, {String? id, int limit = 50}) => [
  for (final t in db.select(
    '''SELECT t.*, p.name AS tname, r.score, (SELECT count(*) FROM replies q WHERE q.task = t.id) AS n,
         (SELECT count(*) FROM replies q WHERE q.task = t.id AND (q.picks IS NOT NULL OR q.photo IS NOT NULL)) AS answered
       FROM tasks t LEFT JOIN topics p ON p.id = t.topic LEFT JOIN results r ON r.item = t.id AND r.student = t.student
       WHERE t.student = ? AND t.status <> ${TaskStatus.none} ${id == null ? '' : 'AND t.id = ?'}
       ORDER BY t.status IN (0, 3, 4) DESC, coalesce(t.done, t.created) DESC LIMIT $limit''',
    [bytesOf(student), if (id != null) bytesOf(id)],
  ))
    Task(
      hexOf(t['id']),
      student,
      subjectOf(db, t['subject']),
      (t['kind'] as int?) ?? 1,
      (t['tname'] as String?) ?? '',
      t['status'] as int,
      (t['marks'] as int?) ?? 0,
      t['status'] == TaskStatus.marked ? t['score'] as int? : null,
      t['due'] as int?,
      (t['done'] as int?) ?? (t['created'] as int?) ?? 0,
      t['n'] as int,
      t['answered'] as int,
    ),
];

class Reply {
  Reply(this.question, this.version, this.lesson, this.marks, this.picks, this.photo, this.score, this.of, this.unsure, this.feedback);
  final String question;
  final String version;
  final String lesson;
  final int marks;

  /// The option chosen in each part.
  final List<int?> picks;

  /// When its picture reached the school.
  final int? photo;
  final int? score;
  final int of;
  final bool unsure;
  final String feedback;
}

List<int?> picksOf(Object? json) => json == null ? const [] : [for (final p in jsonDecode(json as String) as List) (p as num?)?.toInt()];

List<Reply> repliesOf(Db db, String task, String student) => [
  for (final r in db.select(
    '''SELECT r.*, a.score, a.marks AS worth, a.unsure, a.feedback FROM replies r
       LEFT JOIN answers a ON a.item = r.task AND a.question = r.question AND a.student = ?
       WHERE r.task = ? ORDER BY r.position''',
    [bytesOf(student), bytesOf(task)],
  ))
    Reply(
      hexOf(r['question']),
      hexOf(r['version']),
      hexOf(r['lesson']),
      (r['marks'] as int?) ?? 0,
      picksOf(r['picks']),
      r['photo'] as int?,
      r['score'] as int?,
      (r['worth'] as int?) ?? (r['marks'] as int?) ?? 0,
      r['unsure'] != null,
      (r['feedback'] as String?) ?? '',
    ),
];

// ---------- pictures on their way to the school ----------

/// A picture of an answer kept on this device: shown at once, sent when there is a connection.
class Shot {
  Shot(this.file, {this.sent = false, this.error});
  Shot.of(Map j) : this(j['file'] as String, sent: j['sent'] == true, error: j['error'] as String?);
  final String file;
  final bool sent;

  /// Why the school refused it; it is not sent again.
  final String? error;
  Map<String, Object?> toJson() => {'file': file, 'sent': sent, 'error': error};
}

class AnswerUploads {
  AnswerUploads._(this.sync);
  final SchoolSync sync;
  static final _all = <String, AnswerUploads>{};

  static AnswerUploads of(SchoolSync sync) {
    final had = _all[sync.id];
    if (had != null && identical(had.sync, sync)) return had;
    had?.sync.removeListener(had.kick);
    final u = _all[sync.id] = AnswerUploads._(sync);
    sync.addListener(u.kick);
    return u;
  }

  String get _key => 'answers:${sync.id}';
  Json get _kept => {...?sync.store.getJson(_key)};
  Json _task(String task) => {...?(_kept[task] as Map?)?.cast<String, dynamic>()};
  void _keep(String task, Json? v) {
    final all = _kept;
    v == null || v.isEmpty ? all.remove(task) : all[task] = v;
    sync.store.putJson(_key, all.isEmpty ? null : all);
  }

  Map<String, Shot> shots(String task) => {
    for (final e in _task(task).entries)
      if (e.value is Map) e.key: Shot.of(e.value as Map),
  };

  /// Handed in here, but its pictures have not all been sent yet.
  bool handing(String task) => _task(task)['hand'] == true;

  Future<void> add(String task, String question, Uint8List jpeg) async {
    final f = File('${session.dir}/answers/${sync.id}/$task-$question-${DateTime.now().millisecondsSinceEpoch}.jpg');
    await f.parent.create(recursive: true);
    await f.writeAsBytes(jpeg);
    final old = shots(task)[question];
    _keep(task, {..._task(task), question: Shot(f.path, sent: demoMode).toJson()});
    if (old != null) File(old.file).delete().ignore();
    kick();
  }

  Future<void> remove(String task, String question, {required bool atSchool}) async {
    final shot = shots(task)[question];
    if (atSchool || (shot?.sent ?? false)) await api.deleteAnswer(sync.id, task, question);
    _keep(task, _task(task)..remove(question));
    if (shot != null) File(shot.file).delete().ignore();
  }

  void hand(String task, String what) {
    _keep(task, {..._task(task), 'hand': true, 'what': what});
    _ready(task);
    kick();
  }

  /// Hands a task in once nothing of it waits here any more.
  void _ready(String task) {
    final t = _task(task);
    if (t['hand'] != true || shots(task).values.any((s) => !s.sent)) return;
    _keep(task, t..remove('hand'));
    final now = DateTime.now().millisecondsSinceEpoch;
    sync.act(
      'tasks',
      'hand',
      TasksHand(id: bytesOf(task)),
      what: (t['what'] as String?) ?? 'Hand in practice',
      local: (l) => l.put('tasks', {'id': bytesOf(task), 'status': TaskStatus.handed, 'done': now, 'updated': now}),
    );
  }

  bool _busy = false;
  Timer? _again;

  void kick() {
    if (_busy || demoMode || !sync.online || _kept.isEmpty) return;
    _run();
  }

  Future<void> _run() async {
    _busy = true;
    var failed = false;
    try {
      for (final task in _kept.keys.toList()) {
        // Marked or gone: the school has the pictures now.
        final status = sync.db.value('SELECT status FROM tasks WHERE id = ?', [bytesOf(task)]) as int?;
        if (status == TaskStatus.marked) {
          for (final s in shots(task).values) {
            File(s.file).delete().ignore();
          }
          _keep(task, null);
          continue;
        }
        for (final question in shots(task).keys) {
          final shot = shots(task)[question];
          if (shot == null || shot.sent || shot.error != null) continue;
          String? error;
          try {
            await api.putAnswer(sync.id, task, question, await File(shot.file).readAsBytes());
          } on ApiError catch (e) {
            if (e.status < 400 || e.status >= 500 || e.status == 401 || e.status == 429) {
              failed = true;
              continue;
            }
            error = e.status == 409 ? 'This was already handed in.' : 'The school did not take this picture. Take it again.';
          } on FileSystemException {
            error = 'The picture is gone from this device. Take it again.';
          } catch (_) {
            failed = true;
            continue;
          }
          // a newer picture may have been taken meanwhile: that one still has to go
          if (shots(task)[question]?.file != shot.file) {
            failed = true;
            continue;
          }
          final t = _task(task);
          if (error != null) t.remove('hand');
          _keep(task, t..[question] = Shot(shot.file, sent: error == null, error: error).toJson());
        }
        _ready(task);
      }
    } finally {
      _busy = false;
      if (failed) {
        _again?.cancel();
        _again = Timer(const Duration(seconds: 30), kick);
      }
    }
  }
}

/// Rebuilds when a picture is taken, sent or refused.
class _Shots extends StatelessWidget {
  const _Shots({required this.task, required this.builder});
  final String task;
  final Widget Function(BuildContext, Map<String, Shot> shots, bool handing) builder;
  @override
  Widget build(BuildContext context) {
    final up = AnswerUploads.of(School.of(context).sync);
    return Watch<(Map<String, Shot>, bool)>(
      db: up.sync.store.db,
      tables: const {'kv'},
      query: (_) => (up.shots(task), up.handing(task)),
      builder: (context, v) => builder(context, v.$1, v.$2),
    );
  }
}

/// Small enough to send over a phone connection, large enough to read handwriting. Always JPEG.
Future<Uint8List> pictureOf(Uint8List bytes, {int max = 1800}) async {
  final probe = await ui.ImmutableBuffer.fromUint8List(bytes), about = await ui.ImageDescriptor.encoded(probe);
  final long = about.width > about.height ? about.width : about.height;
  final codec = long > max
      ? await about.instantiateCodec(targetWidth: about.width >= about.height ? max : null, targetHeight: about.height > about.width ? max : null)
      : await about.instantiateCodec();
  final image = (await codec.getNextFrame()).image;
  final raw = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  final w = image.width, h = image.height;
  image.dispose();
  return compute(_encode, (raw.buffer, w, h));
}

Uint8List _encode((ByteBuffer, int, int) v) => img.encodeJpg(img.Image.fromBytes(width: v.$2, height: v.$3, bytes: v.$1, numChannels: 4), quality: 82);

// ---------- on the Lessons page ----------

class PracticeGroup extends StatelessWidget {
  const PracticeGroup({super.key, required this.student});
  final String student;
  @override
  Widget build(BuildContext context) => SchoolWatch<List<Task>>(
    tables: taskTables,
    query: (db, s) => tasksOf(db, student, limit: 12),
    builder: (context, all) {
      final s = School.of(context);
      final can = s.access.can('tasks', 'answer', [(scope: Scope.student, object: student)]);
      final todo = [
            for (final t in all)
              if (t.status != TaskStatus.marked) t,
          ],
          done = [
            for (final t in all)
              if (t.status == TaskStatus.marked) t,
          ];
      _fetch(s, todo);
      return Group(
        title: 'Practice',
        trailing: done.length > 2
            ? IconButton(
                tooltip: 'All practice',
                onPressed: () => go(context, TasksPage(student: student)),
                icon: const Icon(LucideIcons.history, size: 19, color: kMuted),
              )
            : null,
        children: [
          for (final t in [...todo, ...done.take(2)]) TaskRow(t, can: can),
          for (final t in todo)
            if (t.kind == 0 && t.status == TaskStatus.open && t.answered == 0 && can)
              for (final e in elsewhere(s, student, t.subject.id))
                Item(
                  icon: LucideIcons.arrowRightLeft,
                  title: 'Use ${t.subject.name} progress from ${e.school}',
                  meta: 'Instead of the starting test',
                  onTap: () => bring(context, student, t.subject, e),
                ),
        ],
      );
    },
  );

  /// So that the questions open without internet.
  void _fetch(SchoolCtx s, List<Task> todo) {
    if (demoMode || !s.sync.online) return;
    final store = contentStoreOf(s.id);
    for (final t in todo.where((t) => t.todo)) {
      for (final r in repliesOf(s.db, t.id, student)) {
        store.question(r.question, r.version).then((q) async {
          for (final m in q.media.keys) {
            await store.media(r.lesson, m);
          }
        }).ignore();
      }
    }
  }
}

class TaskRow extends StatelessWidget {
  const TaskRow(this.t, {super.key, this.can = false});
  final Task t;
  final bool can;
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().millisecondsSinceEpoch, late = t.todo && t.due != null && t.due! < now;
    final handing = AnswerUploads.of(School.of(context).sync).handing(t.id);
    return Item(
      icon: t.kind == 0 ? LucideIcons.compass : LucideIcons.pencilLine,
      tint: t.status == TaskStatus.marked
          ? Tint.teal
          : late
          ? Tint.amber
          : Tint.ink,
      title: t.name,
      tag: t.subject.name,
      meta: handing
          ? 'Sending the pictures'
          : switch (t.status) {
              TaskStatus.making => 'Choosing the questions',
              TaskStatus.handed => 'Being marked',
              TaskStatus.marked => whenWords(t.at),
              TaskStatus.failed => 'Could not be marked. Hand it in again.',
              _ => [
                t.answered == 0 ? plural(t.questions, 'question') : '${t.answered} of ${t.questions} answered',
                if (t.due != null) late ? 'was for ${whenWords(t.due!)}' : 'for ${whenWords(t.due!)}',
              ].join(' · '),
            },
      right: t.score == null ? null : '${t.score} of ${t.marks}',
      rightTint: t.score == null || t.score! * 10 >= t.marks * 6 ? Tint.teal : Tint.amber,
      action: can && t.todo && !handing ? (t.answered == 0 ? 'Start' : 'Continue') : null,
      primary: true,
      onTap: t.status == TaskStatus.making ? null : () => go(context, TaskPage(student: t.student, task: t.id)),
    );
  }
}

/// Everything a student was given, newest first.
class TasksPage extends StatelessWidget {
  const TasksPage({super.key, required this.student});
  final String student;
  @override
  Widget build(BuildContext context) => SchoolWatch<(String, List<Task>)>(
    tables: taskTables,
    query: (db, s) => ((db.value('SELECT name FROM students WHERE id = ?', [bytesOf(student)]) as String?) ?? '', tasksOf(db, student, limit: 200)),
    builder: (context, v) {
      final can = School.of(context).access.can('tasks', 'answer', [(scope: Scope.student, object: student)]);
      return DrillPage(
        title: 'Practice',
        subtitle: v.$1,
        make: Make('practice', context: {'student': student}),
        children: [
          Group(
            title: '',
            empty: 'None yet. It comes after each lesson.',
            children: [for (final t in v.$2) TaskRow(t, can: can)],
          ),
        ],
      );
    },
  );
}

/// Asks which topic, then for five questions on it.
Future<void> askPractice(BuildContext context, String student, Subject subject) async {
  final s = School.of(context);
  if (!s.sync.online && !demoMode) return toast('New questions need the internet. Try again with a connection.', bad: true);
  final topics = s.db.select('SELECT t.id, t.name, p.mastery FROM topics t LEFT JOIN progress p ON p.item = t.id AND p.student = ? WHERE t.subject = ? ORDER BY t.position', [
    bytesOf(student),
    bytesOf(subject.id),
  ]);
  final pick = await pickOne<String>(
    context,
    title: 'Practise ${subject.name}',
    options: [
      ('', 'What needs it most', null),
      for (final t in topics) (hexOf(t['id']), (t['name'] as String?) ?? '', t['mastery'] == null ? null : '${t['mastery']}% right so far'),
    ],
  );
  if (pick == null || !context.mounted) return;
  s.sync.act(
    'tasks',
    'more',
    TasksMore(student: bytesOf(student), subject: bytesOf(subject.id), topic: pick.isEmpty ? null : bytesOf(pick)),
    what: 'Ask for ${subject.name} practice',
  );
  done('Choosing the questions.');
}

// ---------- progress from another school ----------

class Elsewhere {
  Elsewhere(this.school, this.rows);
  final String school;
  final List<({Uint8List item, int kind, int mastery})> rows;
}

/// What this person's other schools know about the same student in a subject. Both follow the same curriculum
/// when they have its topics in common.
List<Elsewhere> elsewhere(SchoolCtx s, String student, String subject) {
  if (demoMode) return const [];
  String plain(Object? name) => '${name ?? ''}'.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  final name = plain(s.db.value('SELECT name FROM students WHERE id = ?', [bytesOf(student)])), me = s.access.self == student;
  final out = <Elsewhere>[];
  for (final other in session.user.schools()) {
    final id = other['id'] as String;
    if (id == s.id) continue;
    final db = session.school(id).db;
    for (final kid in db.select('SELECT id, name, user FROM students WHERE user = ? OR id IN (SELECT student FROM guardians WHERE user = ?)', [s.meBytes, s.meBytes])) {
      if (me ? hexOf(kid['user']) != s.me : plain(kid['name']) != name) continue;
      final rows = db.select(
        'SELECT p.item, p.kind, p.mastery FROM progress p LEFT JOIN lessons l ON l.id = p.item JOIN topics t ON t.id = coalesce(l.topic, p.item) WHERE p.student = ? AND t.subject = ? LIMIT 1000',
        [kid['id'], bytesOf(subject)],
      );
      if (rows.isNotEmpty)
        out.add(
          Elsewhere((other['name'] as String?) ?? 'your other school', [
            for (final r in rows) (item: r['item'] as Uint8List, kind: (r['kind'] as int?) ?? 0, mastery: (r['mastery'] as int?) ?? 0),
          ]),
        );
    }
  }
  return out;
}

void bring(BuildContext context, String student, Subject subject, Elsewhere from) {
  final s = School.of(context);
  s.sync.act(
    'enrolments',
    'share',
    EnrolmentsShare(
      student: bytesOf(student),
      subject: bytesOf(subject.id),
      rows: [for (final r in from.rows) EnrolmentsShare_RowsItem(item: r.item, kind: Int64(r.kind), mastery: Int64(r.mastery.clamp(0, 100)))],
    ),
    what: 'Bring ${subject.name} progress from ${from.school}',
  );
  done('${subject.name} progress shared.', offline: !s.sync.online);
}

// ---------- doing it ----------

class TaskPage extends StatefulWidget {
  const TaskPage({super.key, required this.student, required this.task, this.at = 0});
  final String student;
  final String task;
  final int at;
  @override
  State<TaskPage> createState() => _TaskPageState();
}

class _TaskPageState extends State<TaskPage> {
  late final ContentStore _store = contentStoreOf(School.of(context).id);
  final _questions = <String, Future<Question>>{};
  late int _at = widget.at;
  bool _busy = false;

  Future<Question> _question(Reply r, {bool solved = false}) =>
      _questions.putIfAbsent('$solved${r.question}', () => solved ? _store.solved(r.question, r.version, widget.task) : _store.question(r.question, r.version));

  @override
  Widget build(BuildContext context) => SchoolWatch<(Task?, List<Reply>)>(
    tables: taskTables,
    query: (db, s) => (tasksOf(db, widget.student, id: widget.task).firstOrNull, repliesOf(db, widget.task, widget.student)),
    builder: (context, v) => _Shots(
      task: widget.task,
      builder: (context, shots, handing) {
        final (t, replies) = v;
        if (t == null || replies.isEmpty) {
          return const DrillPage(
            title: 'Practice',
            children: [
              SizedBox(height: 14),
              Note('This practice was replaced by newer questions.', tint: Tint.muted),
            ],
          );
        }
        final can = School.of(context).access.can('tasks', 'answer', [(scope: Scope.student, object: t.student)]);
        if (t.todo && can && !handing) return _sit(context, t, replies, shots);
        return _look(context, t, replies, shots, handing);
      },
    ),
  );

  // ---------- answering ----------

  Widget _sit(BuildContext context, Task t, List<Reply> replies, Map<String, Shot> shots) {
    final at = _at.clamp(0, replies.length - 1), r = replies[at], last = at == replies.length - 1;
    bool has(Reply r) => r.picks.any((p) => p != null) || r.photo != null || shots[r.question] != null;
    void hand() => _hand(context, t, replies.where((r) => !has(r)).length, replies.length);
    final numbers = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (i, x) in replies.indexed)
          Semantics(
            label: 'Question ${i + 1}${has(x) ? ', answered' : ''}',
            button: true,
            excludeSemantics: true,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => setState(() => _at = i),
              child: Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i == at
                      ? Ex.ink
                      : has(x)
                      ? Tint.teal.bg
                      : Ex.white,
                  border: Border.all(
                    color: i == at
                        ? Ex.ink
                        : has(x)
                        ? Tint.teal.bg
                        : kCardBorder,
                  ),
                ),
                child: Text(
                  '${i + 1}',
                  style: Ex.text(
                    size: 13.5,
                    weight: FontWeight.w700,
                    color: i == at
                        ? Ex.white
                        : has(x)
                        ? Tint.teal.fg
                        : kBody,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
    return DrillPage(
      title: t.name,
      subtitle: t.subject.name,
      nav: StepNav(first: at == 0, last: last, onPrevious: () => setState(() => _at = at - 1), onNext: () => setState(() => _at = at + 1), onSave: hand, save: 'Submit'),
      children: [
        const SizedBox(height: 12),
        numbers,
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: _Card(
              key: ValueKey(r.question),
              child: FutureBuilder<Question>(
                future: _question(r),
                builder: (context, snap) {
                  final q = snap.data;
                  if (q == null)
                    return snap.hasError
                        ? _retry(r)
                        : const Padding(
                            padding: EdgeInsets.all(20),
                            child: Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
                          );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      UnreviewedQuestionTag(store: _store, question: r.question),
                      QuestionView(q: q, lesson: r.lesson, load: _store.media, spaces: false, picks: r.picks, onPick: (part, option) => _pick(t, r, part, option)),
                      if (q.parts.any((p) => p.options.isEmpty)) ...[const SizedBox(height: 18), _photo(context, t, r, shots[r.question])],
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _retry(Reply r) => Column(
    children: [
      Text(
        'This question is not on this device yet. Connect to the internet to get it.',
        textAlign: TextAlign.center,
        style: Ex.text(size: 14, color: kMuted, height: 1.45),
      ),
      const SizedBox(height: 12),
      OutlinedButton(onPressed: () => setState(() => _questions.clear()), child: const Text('Retry')),
    ],
  );

  void _pick(Task t, Reply r, int part, int option) {
    final s = School.of(context), picks = [...r.picks];
    while (picks.length <= part) {
      picks.add(null);
    }
    picks[part] = picks[part] == option ? null : option; // tapping it again takes it back
    final some = picks.any((p) => p != null);
    s.sync.act(
      'tasks',
      'answer',
      TasksAnswer(
        id: bytesOf(t.id),
        question: bytesOf(r.question),
        picks: [
          for (final (i, p) in picks.indexed)
            if (p != null) TasksAnswer_PicksItem(part: Int64(i), option: Int64(p)),
        ],
      ),
      what: 'Answer a ${t.subject.name} question',
      local: (l) =>
          l.put('replies', {'task': bytesOf(t.id), 'question': bytesOf(r.question), 'picks': some ? jsonEncode(picks) : null, 'updated': DateTime.now().millisecondsSinceEpoch}),
    );
  }

  Widget _photo(BuildContext context, Task t, Reply r, Shot? shot) {
    final phone = Platform.isAndroid || Platform.isIOS;
    if (shot == null && r.photo == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Write your answer on paper, then ${phone ? 'photograph it' : 'add a picture of it'}.', style: Ex.text(size: 14, color: kMuted, height: 1.45)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                  onPressed: _busy ? null : () => _take(t, r, camera: phone),
                  icon: Icon(phone ? LucideIcons.camera : LucideIcons.imagePlus, size: 20),
                  label: Text(
                    _busy
                        ? 'Wait…'
                        : phone
                        ? 'Photograph'
                        : 'Picture',
                  ),
                ),
              ),
              if (phone)
                IconButton(
                  tooltip: 'Choose a picture from the phone',
                  onPressed: _busy ? null : () => _take(t, r, camera: false),
                  icon: const Icon(LucideIcons.imagePlus, size: 21),
                ),
            ],
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnswerPicture(task: t.id, reply: r, shot: shot),
        if (shot?.error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Note(shot!.error!, tint: Tint.amber),
          ),
        Row(
          children: [
            if (shot != null && !shot.sent && shot.error == null) Text('Sends when you are online', style: Ex.text(size: 12.5, color: kMuted)),
            const Spacer(),
            IconButton(
              tooltip: 'Take it again',
              onPressed: _busy ? null : () => _take(t, r, camera: phone),
              icon: const Icon(LucideIcons.refreshCw, size: 20),
            ),
            IconButton(tooltip: 'Remove the picture', onPressed: _busy ? null : () => _remove(t, r), icon: const Icon(LucideIcons.trash2, size: 20)),
          ],
        ),
      ],
    );
  }

  Future<void> _take(Task t, Reply r, {required bool camera}) async {
    final up = AnswerUploads.of(School.of(context).sync);
    setState(() => _busy = true);
    try {
      String? path;
      if (camera && !demoMode) {
        path = (await CunningDocumentScanner.scanDocuments(noOfPages: 1))?.images.firstOrNull;
      } else {
        path = (await FilePicker.platform.pickFiles(dialogTitle: 'Choose the picture of your answer', type: FileType.image))?.files.firstOrNull?.path;
      }
      if (path == null) return;
      await up.add(t.id, r.question, await pictureOf(await File(path).readAsBytes()));
      if (camera) unawaited(CunningDocumentScanner.cleanCache().then((_) {}, onError: (_) {}));
    } on CunningDocumentScannerException catch (e) {
      toast(
        e.code == 'permission_denied'
            ? 'Eduxal needs the camera for this. Allow it in your phone settings, or choose a picture instead.'
            : 'The camera did not open. Choose a picture instead.',
        bad: true,
      );
    } catch (_) {
      toast('That picture could not be opened. Try another one.', bad: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(Task t, Reply r) async {
    setState(() => _busy = true);
    try {
      await AnswerUploads.of(School.of(context).sync).remove(t.id, r.question, atSchool: r.photo != null);
    } catch (_) {
      toast('Removing a sent picture needs the internet. You can still take it again.', bad: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _hand(BuildContext context, Task t, int empty, int all) async {
    if (empty == all) return toast('Answer at least one question first.', bad: true);
    final ok = await confirm(
      context,
      title: 'Hand in?',
      body: empty == 0
          ? 'You cannot change the answers after that.'
          : '${empty == 1 ? 'One question has' : '$empty questions have'} no answer and ${empty == 1 ? 'gets' : 'get'} no marks. You cannot change the answers after that.',
      yes: 'Submit',
    );
    if (!ok || !context.mounted) return;
    final s = School.of(context);
    AnswerUploads.of(s.sync).hand(t.id, 'Hand in ${t.subject.name}: ${t.name}');
    done('Handed in.', offline: !s.sync.online);
  }

  // ---------- afterwards ----------

  Widget _look(BuildContext context, Task t, List<Reply> replies, Map<String, Shot> shots, bool handing) {
    final marked = t.status == TaskStatus.marked;
    final right = replies.where((r) => r.score != null && r.score! >= r.of).length;
    final unsure = marked && replies.any((r) => r.unsure);
    return DetailPage(
      kind: t.kind == 0 ? 'Starting test' : 'Practice',
      hero: DetailHero(
        leading: HeroIcon(t.kind == 0 ? LucideIcons.clipboardList : LucideIcons.notebookPen),
        title: t.name,
        subtitle: t.subject.name,
        chips: [if (marked) const Pill('Marked', tint: Tint.teal) else if (t.status == TaskStatus.handed && !handing) const Pill('Being marked', tint: Tint.ink)],
        closeRoom: false,
      ),
      attention: [
        if (handing) (text: 'The pictures are being sent. It is handed in as soon as they arrive.', tone: Tone.wait),
        if (!marked && !handing && t.status != TaskStatus.handed) (text: 'Not handed in yet', tone: Tone.wait),
        if (unsure) (text: 'A teacher may still change some marks', tone: Tone.wait),
      ],
      facts: [
        KeyFact('Score', t.score == null ? 'Not marked' : '${t.score} of ${t.marks}', tone: t.score == null ? null : (t.score! * 2 < t.marks ? Tone.wait : Tone.ok)),
        KeyFact(marked ? 'Fully right' : 'Answered', marked ? '$right of ${replies.length}' : '${t.answered} of ${t.questions}'),
      ],
      details: [
        ('Questions', '${t.questions}'),
        ('Marks', '${t.marks}'),
        (t.status == TaskStatus.open || t.status == TaskStatus.failed ? 'Given' : 'Handed in', date(t.at)),
        if (t.due != null) ('Due', date(t.due)),
      ],
      children: [
        Group(
          title: 'Questions',
          count: replies.length,
          children: [
            for (final (i, r) in replies.indexed)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Question ${i + 1}',
                            style: Ex.text(size: 13, weight: FontWeight.w700, color: kMuted),
                          ),
                        ),
                        if (marked && r.score != null)
                          Pill(
                            '${r.score} of ${r.of}',
                            tint: r.score! >= r.of
                                ? Tint.teal
                                : r.score == 0
                                ? Tint.red
                                : Tint.amber,
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    UnreviewedQuestionTag(store: _store, question: r.question),
                    FutureBuilder<Question>(
                      future: _question(r, solved: marked),
                      builder: (context, snap) => snap.data == null
                          ? (snap.hasError ? _retry(r) : const LinearProgressIndicator(minHeight: 2))
                          : QuestionView(
                              q: snap.data!,
                              lesson: r.lesson,
                              load: _store.media,
                              spaces: false,
                              picks: r.picks,
                              answers: marked && snap.data!.parts.any((p) => p.rubric.isNotEmpty),
                            ),
                    ),
                    if (r.photo != null || shots[r.question] != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: AnswerPicture(task: t.id, reply: r, shot: shots[r.question]),
                      ),
                    if (r.feedback.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Note(r.feedback, icon: LucideIcons.messageSquare),
                      ),
                    if (marked && r.unsure)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text('A teacher may still change this mark.', style: Ex.text(size: 13, color: kMuted)),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
    decoration: BoxDecoration(
      color: Ex.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: kCardBorder),
    ),
    child: child,
  );
}

final _pictures = <String, Future<Uint8List?>>{};

/// The photographed answer; tapping it opens it whole.
class AnswerPicture extends StatelessWidget {
  const AnswerPicture({super.key, required this.task, required this.reply, this.shot});
  final String task;
  final Reply reply;
  final Shot? shot;
  @override
  Widget build(BuildContext context) {
    final school = School.of(context).id, file = shot?.file, key = file ?? '$task/${reply.question}/${reply.photo}';
    return FutureBuilder<Uint8List?>(
      future: _pictures.putIfAbsent(key, () async {
        try {
          if (file != null && await File(file).exists()) return await File(file).readAsBytes();
          if (demoMode) return null;
          return await api.answerPhoto(school, task, reply.question);
        } catch (_) {
          _pictures.remove(key);
          return null;
        }
      }),
      builder: (context, snap) => ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 220,
          color: kBg,
          alignment: Alignment.center,
          child: snap.data == null
              ? Text(snap.connectionState == ConnectionState.done ? 'The picture shows here when you are online.' : '', style: Ex.text(size: 13.5, color: kMuted))
              : InkWell(
                  onTap: () => Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute<void>(
                      builder: (_) => Scaffold(
                        appBar: AppBar(title: const Text('Answer')),
                        body: InteractiveViewer(maxScale: 6, child: Center(child: Image.memory(snap.data!))),
                      ),
                    ),
                  ),
                  child: Image.memory(snap.data!, fit: BoxFit.contain, width: double.infinity, height: 220),
                ),
        ),
      ),
    );
  }
}
