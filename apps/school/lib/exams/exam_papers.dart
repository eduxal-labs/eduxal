// The question papers of an automatic exam: put together from what each paper covers (one or more versions, the marks exactly what it is out of, balanced over
// topics and levels, no question twice in the exam), checked by the responsible teacher on a page that shows the questions, accepted, and only then printed
// with the QR codes the scanning reads. Scanning, marking and results go on as for any piece of work.

import 'dart:convert';
import 'dart:typed_data';

import 'package:eduxal_core/content.dart' as content;
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../content/compose.dart' show Pick, Pinned, composePapers, ContentMissing;
import '../content/paper_pdf.dart';
import '../content/pins.dart' show parsePins;
import '../content/store.dart';
import '../content/unreviewed.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../data/takes.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/pdf_preview.dart';
import '../ui/scope.dart';
import 'exam_compose.dart';
import 'exam_data.dart';
import 'grade_fold.dart';
import 'plan.dart';

/// What the school keeps of a paper's questions: its versions as the lists the students have, in the order of the first student who has each.
class PaperVersions {
  PaperVersions(this.lists, this.students);

  /// The lists, one for each version (question, version, lesson).
  final List<List<Pinned>> lists;

  /// Student to the index of their version.
  final Map<String, int> students;
  bool get isEmpty => lists.isEmpty;
}

PaperVersions versionsOfPaper(Db db, String paper) {
  final lists = <String, int>{};
  final out = <List<Pinned>>[];
  final who = <String, int>{};
  for (final r in db.select('SELECT p.student, p.list FROM picks p JOIN students s ON s.id = p.student WHERE p.item = ? ORDER BY s.name', [bytesOf(paper)])) {
    final text = (r['list'] as String?) ?? '[]';
    final at = lists.putIfAbsent(text, () {
      out.add(parsePins(text));
      return out.length - 1;
    });
    who[hexOf(r['student'])] = at;
  }
  return PaperVersions(out, who);
}

/// The questions the other papers of this exam already have (so that none is used twice).
Set<String> usedInExam(Db db, String exam, {String? except}) {
  final used = <String>{};
  for (final r in db.select('SELECT k.list FROM picks k JOIN papers p ON p.id = k.item WHERE p.exam = ?${except == null ? '' : ' AND p.id != ?'}', [bytesOf(exam), if (except != null) bytesOf(except)])) {
    for (final q in parsePins((r['list'] as String?) ?? '[]')) {
      used.add(q.question);
    }
  }
  return used;
}

/// The published questions of what a paper covers.
Future<List<Q>> poolFor(SchoolCtx s, Cover cover) async {
  final store = contentStoreFor(s.id);
  final out = <Q>[];
  final seen = <String>{};
  Future<List<Published>> of(String topic) async => [...(await store.topic(topic)).questions, if (s.access.test) ...await unreviewedOf(s, topic).catchError((_) => <Published>[])];
  for (final t in cover.topics) {
    for (final q in await of(t)) {
      if (seen.add(q.id)) out.add(Q(id: q.id, version: q.version, marks: q.marks, difficulty: q.difficulty, topic: t, lesson: q.lesson));
    }
  }
  final byTopic = <String, Set<String>>{};
  for (final l in cover.lessons) {
    final t = s.db.value('SELECT topic FROM lessons WHERE id = ?', [bytesOf(l)]);
    if (t != null && !cover.topics.contains(hexOf(t))) (byTopic[hexOf(t)] ??= {}).add(l);
  }
  for (final e in byTopic.entries) {
    for (final q in await of(e.key)) {
      if (q.lesson != null && e.value.contains(q.lesson) && seen.add(q.id)) out.add(Q(id: q.id, version: q.version, marks: q.marks, difficulty: q.difficulty, topic: e.key, lesson: q.lesson));
    }
  }
  return out;
}

String listJson(List<Q> qs) => jsonEncode([for (final q in qs) [q.id, q.version, q.lesson]]);

/// Students of a paper that this person may make papers for, class by class in name order: (student, class).
List<(String, String)> studentsOfPaper(SchoolCtx s, String exam, XmPaper p, ExamPlan plan, {bool onlyMine = true}) {
  final takes = Takes.of(s.db);
  final out = <(String, String)>[];
  for (final c in classesOfGrade(s.db, p.grade)) {
    if (plan.leftOut.contains(c.id)) continue;
    if (onlyMine && !s.access.can('results', 'pin', [(scope: 2, object: c.id), (scope: 3, object: p.subject), (scope: 1, object: p.grade)]) && !s.access.owner) continue;
    for (final k in classStudents(s.db, c.id)) {
      if (takes.takes(k.id, p.subject)) out.add((k.id, c.id));
    }
  }
  return out;
}

/// Make the papers of [papers] (all of the exam when null) from what each covers, [versions] of each, and keep the questions in the school. Returns what to say.
Future<List<String>> makeExamPapers(SchoolCtx s, String exam, {List<String>? papers, int versions = 1, int seed = 1}) async {
  final all = examPapers(s.db, exam);
  final plan = ExamPlan.decode(s.db.value('SELECT plan FROM exam_setups WHERE exam = ?', [bytesOf(exam)]) as String?);
  final todo = [for (final p in all) if (papers == null || papers.contains(p.id)) p];
  final said = <String>[];
  final used = usedInExam(s.db, exam, except: null);
  // the questions of a paper that is made again are free again
  for (final p in todo) {
    for (final q in versionsOfPaper(s.db, p.id).lists.expand((l) => l)) {
      used.remove(q.question);
    }
  }
  final made = <dynamic>[];
  for (final p in todo) {
    if (s.db.value('SELECT accepted FROM papers WHERE id = ?', [bytesOf(p.id)]) != null) {
      said.add('${p.gradeName} ${p.title} is accepted: take the acceptance back first.');
      continue;
    }
    final cover = plan.cover[p.id];
    if (cover == null || cover.isEmpty) {
      said.add('${p.gradeName} ${p.title} covers nothing: choose topics in the steps.');
      continue;
    }
    final pool = await poolFor(s, cover);
    final c = composePaper(pool: pool, marks: p.marks, versions: versions, used: used, seed: seed + p.id.hashCode, name: '${p.gradeName} ${p.title}');
    said.addAll(c.words);
    if (c.versions.every((v) => v.questions.isEmpty)) continue;
    final students = studentsOfPaper(s, exam, p, plan);
    if (students.isEmpty) {
      said.add('${p.gradeName} ${p.title}: you may not make papers for any class of it.');
      continue;
    }
    final byClass = <String, int>{};
    final picks = <(String, String)>[];
    for (final (st, cl) in students) {
      final i = byClass[cl] = (byClass[cl] ?? -1) + 1;
      picks.add((st, listJson(c.versions[i % c.versions.length].questions)));
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    for (var from = 0; from < picks.length; from += 1500) {
      final part = picks.sublist(from, (from + 1500).clamp(0, picks.length));
      s.sync.act(
        'exam_work',
        'compose',
        ExamWorkCompose(exam: bytesOf(exam), paper: bytesOf(p.id), picks: [for (final (st, l) in part) ExamWorkCompose_PicksItem(student: bytesOf(st), list: l)], versions: from == 0 ? Int64(c.versions.length) : null),
        what: 'Make the papers of ${p.gradeName} ${p.title}',
        local: (l) {
          for (final (st, list) in part) {
            l.put('picks', {'student': bytesOf(st), 'item': bytesOf(p.id), 'list': list, 'created': now, 'accepted': null, 'updated': now});
          }
          if (from == 0) l.put('papers', {'id': bytesOf(p.id), 'versions': c.versions.length});
        },
      );
    }
    for (final v in c.versions) {
      made.add(_Made([for (final q in v.questions) _U(q.id, q.version, pool.any((x) => x.id == q.id && _unrev(x)))]));
    }
  }
  if (s.access.test && made.isNotEmpty) await pinUnreviewed(s, made).catchError((_) {});
  return said;
}

bool _unrev(Q q) => false;

class _U {
  _U(this.id, this.version, this.unreviewed);
  final String id;
  final String version;
  final bool unreviewed;
}

class _Made {
  _Made(this.questions);
  final List<_U> questions;
}

// ---------------------------------------------------------------------------------------------------------------------------------

String paperState(Db db, XmPaper p) {
  final v = versionsOfPaper(db, p.id);
  final accepted = db.value('SELECT accepted FROM papers WHERE id = ?', [bytesOf(p.id)]) != null;
  if (v.isEmpty) return 'No questions yet';
  return accepted ? 'Checked and accepted' : 'Made, not checked yet';
}

class ExamPapersPage extends StatelessWidget {
  const ExamPapersPage({super.key, required this.exam});
  final String exam;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<(List<XmPaper>, Map<String, int>)>(
      tables: const {'papers', 'picks', 'exam_setups'},
      query: (db, s) => (examPapers(db, exam), {for (final p in examPapers(db, exam)) p.id: versionsOfPaper(db, p.id).lists.length}),
      builder: (context, v) {
        final (papers, counts) = v;
        final a = s.access;
        final canMake = a.anywhere('exam_work', 'compose') && s.db.count('SELECT count(*) FROM exam_setups WHERE exam = ?', [bytesOf(exam)]) > 0;
        final none = [for (final p in papers) if ((counts[p.id] ?? 0) == 0) p];
        return DrillPage(
          title: 'Question papers',
          subtitle: 'Made from what each paper covers',
          action: canMake && none.isNotEmpty ? 'Make the papers' : null,
          onAction: () => _make(context, [for (final p in none) p.id]),
          children: [
            const Note('The app puts each paper together from the questions of the topics it covers: marks exactly as set, a spread over topics and levels, no question twice in the exam. Someone who teaches the subject checks and accepts it before it is printed.', tint: Tint.muted),
            // the grades are listed closed, each with how far its papers are; a tap opens one and closes the other
            GradeFolds(
              top: 20,
              items: [
                for (final g in {for (final p in papers) p.gradeName})
                  () {
                    final mine = [for (final p in papers) if (p.gradeName == g) p];
                    final made = mine.where((p) => (counts[p.id] ?? 0) > 0).length;
                    final checked = mine.where((p) => paperState(s.db, p).startsWith('Checked')).length;
                    return GradeFoldItem(
                      id: g,
                      title: g,
                      tint: checked == mine.length ? Tint.teal : Tint.ink,
                      summary: '${plural(mine.length, 'paper')}, ${made == 0 ? 'none made yet' : '$made made'}${checked > 0 ? ', $checked checked' : ''}',
                      body: (context) => foldRows([
                        for (final p in mine)
                          Item(
                            icon: (counts[p.id] ?? 0) == 0 ? Icons.quiz_outlined : (paperState(s.db, p).startsWith('Checked') ? Icons.check_circle_outline : Icons.fact_check_outlined),
                            tint: paperState(s.db, p).startsWith('Checked') ? Tint.teal : ((counts[p.id] ?? 0) == 0 ? Tint.muted : Tint.amber),
                            title: p.title,
                            meta: '${p.marks} marks · ${paperState(s.db, p)}${(counts[p.id] ?? 0) > 1 ? ' · ${counts[p.id]} versions' : ''}',
                            chevron: true,
                            onTap: () => go(context, ExamPaperPage(exam: exam, paper: p.id)),
                          ),
                      ]),
                    );
                  }(),
              ],
            ),
          ],
        );
      },
    );
  }

  Future<void> _make(BuildContext context, List<String> ids) async {
    final v = await _askVersions(context);
    if (v == null || !context.mounted) return;
    await _doMake(context, exam, ids, v);
  }
}

Future<int?> _askVersions(BuildContext context) => pickOne<int>(
  context,
  title: 'How many versions of each paper?',
  options: const [(1, 'One: everyone has the same paper', null), (2, 'Two: neighbours have different papers', 'Versions A and B'), (3, 'Three', null), (4, 'Four', null)],
);

Future<void> _doMake(BuildContext context, String exam, List<String> ids, int versions) async {
  final s = School.of(context);
  toast('Making the papers…');
  try {
    final said = await makeExamPapers(s, exam, papers: ids, versions: versions);
    if (!context.mounted) return;
    if (said.isEmpty) {
      done('The papers are made. Check them, then accept them.', offline: !s.sync.online);
    } else {
      await confirm(context, title: 'Made, with notes', body: said.take(8).join('\n\n'), yes: 'OK', no: 'Close');
    }
  } on ContentMissing {
    toast('Some questions are not on this device yet. Connect to the internet once and try again.', bad: true);
  } catch (e) {
    toast('Could not make the papers: $e', bad: true);
  }
}

/// One paper: its state, make it, check it, accept it, print it.
class ExamPaperPage extends StatelessWidget {
  const ExamPaperPage({super.key, required this.exam, required this.paper});
  final String exam;
  final String paper;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<(XmPaper?, PaperVersions, bool)>(
      tables: const {'papers', 'picks', 'sheets'},
      query: (db, s) {
        final p = examPapers(db, exam).where((x) => x.id == paper).firstOrNull;
        return (p, versionsOfPaper(db, paper), db.value('SELECT accepted FROM papers WHERE id = ?', [bytesOf(paper)]) != null);
      },
      builder: (context, v) {
        final (p, versions, accepted) = v;
        if (p == null) return const DrillPage(title: 'Paper', children: [SizedBox(height: 16), Note('This paper is no longer in the exam.', tint: Tint.muted)]);
        final a = s.access;
        final scanned = s.db.count('SELECT count(*) FROM sheets WHERE item = ?', [bytesOf(paper)]) > 0;
        return DetailPage(
          kind: 'Paper',
          hero: DetailHero(
            leading: const HeroIcon(Icons.quiz_outlined),
            title: '${p.gradeName} ${p.title}',
            subtitle: '${p.marks} marks${p.minutes == null ? '' : ' · ${p.minutes} minutes'}',
            chips: [ToneChip(versions.isEmpty ? 'No questions yet' : (accepted ? 'Accepted' : 'To be checked'), tone: accepted ? Tone.ok : Tone.wait)],
            closeRoom: false,
          ),
          actions: [
            if (a.anywhere('exam_work', 'compose') && !accepted && !scanned) Tip(icon: versions.isEmpty ? Icons.auto_awesome_outlined : Icons.replay_outlined, label: versions.isEmpty ? 'Make it' : 'Make again', primary: versions.isEmpty, onPressed: () => _make(context)),
            if (!versions.isEmpty) Tip(icon: Icons.fact_check_outlined, label: 'Check', primary: !versions.isEmpty && !accepted, onPressed: () => go(context, CheckExamPaperPage(exam: exam, paper: paper))),
            if (!versions.isEmpty && accepted) Tip(icon: Icons.print_outlined, label: 'Print', primary: true, onPressed: () => printExamPaper(context, exam, p)),
            if (!versions.isEmpty && accepted) Tip(icon: Icons.key_outlined, label: 'Marking scheme', onPressed: () => printExamPaper(context, exam, p, scheme: true)),
          ],
          facts: [KeyFact('Versions', '${versions.lists.length}'), KeyFact('Students', '${versions.students.length}'), KeyFact('Questions', versions.isEmpty ? '—' : '${versions.lists.first.length}')],
          children: [
            const SizedBox(height: 14),
            Note(
              accepted ? 'Accepted: it can be printed. Scanned pages are read and marked as for any paper.' : (versions.isEmpty ? 'The papers are made from what the paper covers.' : 'Look at the questions first. Nothing is printed until someone who teaches the subject accepts them.'),
              tint: Tint.muted,
            ),
          ],
        );
      },
    );
  }

  Future<void> _make(BuildContext context) async {
    final v = await _askVersions(context);
    if (v == null || !context.mounted) return;
    await _doMake(context, exam, [paper], v);
  }
}

/// The page where the questions of a paper are looked at: every version, with the answers, and a way to take a question out for another of the same marks.
class CheckExamPaperPage extends StatefulWidget {
  const CheckExamPaperPage({super.key, required this.exam, required this.paper});
  final String exam;
  final String paper;
  @override
  State<CheckExamPaperPage> createState() => _CheckExamPaperPageState();
}

class _CheckExamPaperPageState extends State<CheckExamPaperPage> {
  var _version = 0;
  final _loaded = <String, content.Question>{};
  Future<void>? _loading;
  String? _error;

  Future<void> _load(SchoolCtx s, PaperVersions v) async {
    final store = contentStoreFor(s.id);
    try {
      for (final l in v.lists) {
        for (final q in l) {
          final k = '${q.question}/${q.version}';
          if (_loaded.containsKey(k)) continue;
          _loaded[k] = await store.question(q.question, q.version);
        }
      }
      if (mounted) setState(() => _error = null);
    } catch (_) {
      if (mounted) setState(() => _error = notOnDeviceWords);
    }
  }

  static const notOnDeviceWords = 'These questions are not on this device yet. Connect to the internet once and open this again.';

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<(XmPaper?, PaperVersions, bool)>(
      tables: const {'papers', 'picks'},
      query: (db, s) => (examPapers(db, widget.exam).where((x) => x.id == widget.paper).firstOrNull, versionsOfPaper(db, widget.paper), db.value('SELECT accepted FROM papers WHERE id = ?', [bytesOf(widget.paper)]) != null),
      builder: (context, d) {
        final (p, v, accepted) = d;
        if (p == null || v.isEmpty) return const DrillPage(title: 'Check the questions', children: [SizedBox(height: 16), Note('There are no questions to check yet.', tint: Tint.muted)]);
        _loading ??= _load(s, v);
        final i = _version.clamp(0, v.lists.length - 1);
        final list = v.lists[i];
        final marks = list.fold<int>(0, (n, q) => n + (_loaded['${q.question}/${q.version}']?.marks ?? 0));
        final can = s.access.anywhere('exam_work', 'accept');
        final store = contentStoreFor(s.id);
        return DrillPage(
          title: '${p.gradeName} ${p.title}', named: true,
          subtitle: 'Check the questions · ${p.marks} marks',
          action: can ? (accepted ? 'Take the acceptance back' : 'Accept the questions') : null,
          onAction: () => _accept(context, p, accepted),
          children: [
            if (v.lists.length > 1) Segments<int>(items: [for (var k = 0; k < v.lists.length; k++) (k, 'Version ${String.fromCharCode(65 + k)}')], value: i, onChanged: (k) => setState(() => _version = k)),
            const SizedBox(height: 12),
            Note(
              marks == p.marks ? 'Out of $marks marks, as set. ${plural(list.length, 'question')}.' : 'Out of $marks marks; the paper is set out of ${p.marks}.',
              tint: marks == p.marks ? Tint.teal : Tint.amber,
              icon: marks == p.marks ? Icons.check_circle_outline : Icons.warning_amber_rounded,
            ),
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Note(_error!, tint: Tint.amber)),
            for (final (n, q) in list.indexed)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: kCardBorder)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_loaded['${q.question}/${q.version}'] == null)
                        const Text('Loading the question…')
                      else
                        content.QuestionView(q: _loaded['${q.question}/${q.version}']!, lesson: q.lesson, load: store.media, number: n + 1, answers: true, spaces: false),
                      if (!accepted && s.access.anywhere('exam_work', 'compose'))
                        Align(alignment: Alignment.centerRight, child: Tip(icon: Icons.swap_horiz, label: 'Another', hint: 'Put another question of the same marks here', onPressed: () => _swap(context, p, i, n))),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _accept(BuildContext context, XmPaper p, bool accepted) async {
    final s = School.of(context);
    final ok = await confirm(
      context,
      title: accepted ? 'Take the acceptance back?' : 'Accept these questions?',
      body: accepted ? 'The paper cannot be printed until it is accepted again, and the questions may be changed.' : 'They are the questions of ${p.gradeName} ${p.title}. After this it can be printed.',
      yes: accepted ? 'Take it back' : 'Accept',
    );
    if (!ok) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    s.sync.act(
      'exam_work',
      'accept',
      ExamWorkAccept(exam: bytesOf(widget.exam), papers: [bytesOf(widget.paper)], undo: accepted ? true : null),
      what: '${accepted ? 'Take back the acceptance of' : 'Accept'} ${p.gradeName} ${p.title}',
      local: (l) {
        l.put('papers', {'id': bytesOf(widget.paper), 'accepted': accepted ? null : now});
        for (final r in s.db.select('SELECT student FROM picks WHERE item = ?', [bytesOf(widget.paper)])) {
          l.put('picks', {'student': r['student'], 'item': bytesOf(widget.paper), 'accepted': accepted ? null : now});
        }
      },
    );
    done(accepted ? 'The acceptance is taken back.' : 'Accepted. It can be printed now.', offline: !s.sync.online);
  }

  /// Another question of the same marks, not used anywhere in the exam, from what the paper covers: in this version, for the students who have it.
  Future<void> _swap(BuildContext context, XmPaper p, int version, int index) async {
    final s = School.of(context);
    final plan = ExamPlan.decode(s.db.value('SELECT plan FROM exam_setups WHERE exam = ?', [bytesOf(widget.exam)]) as String?);
    final cover = plan.cover[widget.paper];
    if (cover == null) return toast('The plan of this exam is not on this device.', bad: true);
    final v = versionsOfPaper(s.db, widget.paper);
    final list = v.lists[version];
    final was = list[index];
    final old = _loaded['${was.question}/${was.version}']?.marks;
    final used = {...usedInExam(s.db, widget.exam), for (final x in v.lists.expand((l) => l)) x.question};
    final pool = await poolFor(s, cover);
    final cands = [for (final q in pool) if (!used.contains(q.id) && (old == null || q.marks == old)) q];
    if (cands.isEmpty) return toast('There is no other free question of the same marks.', bad: true);
    final pick = cands[(DateTime.now().millisecond) % cands.length];
    final next = [for (final (i, q) in list.indexed) i == index ? Q(id: pick.id, version: pick.version, marks: pick.marks, difficulty: pick.difficulty, topic: pick.topic, lesson: pick.lesson) : Q(id: q.question, version: q.version, marks: _loaded['${q.question}/${q.version}']?.marks ?? 0, difficulty: 1, topic: '', lesson: q.lesson)];
    final students = [for (final e in v.students.entries) if (e.value == version) e.key];
    final text = listJson(next);
    final now = DateTime.now().millisecondsSinceEpoch;
    s.sync.act(
      'exam_work',
      'compose',
      ExamWorkCompose(exam: bytesOf(widget.exam), paper: bytesOf(widget.paper), picks: [for (final st in students) ExamWorkCompose_PicksItem(student: bytesOf(st), list: text)]),
      what: 'Change a question of ${p.title}',
      local: (l) {
        for (final st in students) {
          l.put('picks', {'student': bytesOf(st), 'item': bytesOf(widget.paper), 'list': text, 'updated': now});
        }
      },
    );
    _loading = null;
  }
}

/// The PDF of the papers (or the marking scheme) of a paper for everyone who sits it: each student's pinned questions, with the QR codes the scanning reads.
Future<Uint8List> examPaperPdf(SchoolCtx s, String exam, XmPaper p, {bool scheme = false}) async {
  final examName = (s.db.value('SELECT name FROM exams WHERE id = ?', [bytesOf(exam)]) as String?) ?? 'Exam';
  final store = contentStoreFor(s.id);
  final plan = ExamPlan.decode(s.db.value('SELECT plan FROM exam_setups WHERE exam = ?', [bytesOf(exam)]) as String?);
  final pins = <String, List<Pinned>>{
    for (final r in s.db.select('SELECT student, list FROM picks WHERE item = ?', [bytesOf(p.id)])) hexOf(r['student']): parsePins((r['list'] as String?) ?? '[]'),
  };
  final who = <Pick>[];
  for (final c in classesOfGrade(s.db, p.grade)) {
    if (plan.leftOut.contains(c.id)) continue;
    for (final k in classStudents(s.db, c.id)) {
      if (pins.containsKey(k.id)) who.add(Pick(k.id, k.name, '${k.number}', c.name));
    }
  }
  final made = await composePapers(db: s.db, store: store, item: p.id, subject: p.subject, topics: const [], students: who, marks: p.marks, pins: pins, strict: true);
  final info = PaperInfo(school: s.name, title: '$examName · ${p.title}', subject: p.subjectName, item: p.id, minutes: p.minutes);
  return scheme ? buildScheme(info, made, store) : buildPapers(info, made, store);
}

/// Print the papers (or the marking scheme) of a paper for everyone who sits it, in the preview.
Future<void> printExamPaper(BuildContext context, String exam, XmPaper p, {bool scheme = false}) async {
  final s = School.of(context);
  final examName = (s.db.value('SELECT name FROM exams WHERE id = ?', [bytesOf(exam)]) as String?) ?? 'Exam';
  final file = '$examName-${p.gradeName}-${p.title}'.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
  await openPdfPreview(context, title: scheme ? 'Marking scheme' : 'Question papers', file: scheme ? '$file-marking-scheme.pdf' : '$file.pdf', make: () => examPaperPdf(s, exam, p, scheme: scheme));
}
