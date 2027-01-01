// Marking Accuracy and the answer sets of a Test school: reached from the exam or assessment they are about (see
// AnswerTools). Each page talks to the school through a TestCall; the school decides who may use them.

import 'package:eduxal_core/eduxal_core.dart' show ExBar, ExChip, ExChoice, ExSelect, ExSwitchTile;
import 'package:eduxal_school/ui/icons.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'dart:typed_data';

import '../api.dart';
import '../content/paper_pdf.dart';
import '../content/store.dart';
import '../data/ids.dart';
import '../ui/kit.dart' show CardList, Item, pageName;
import '../ui/scope.dart';
import 'test_school.dart';

Widget _columns(BuildContext context, List<Widget> children) {
  final wide = MediaQuery.of(context).size.width >= 720;
  if (!wide) return ListView(padding: const EdgeInsets.all(16), children: children);
  final half = (children.length + 1) ~/ 2;
  return Padding(
    padding: const EdgeInsets.all(16),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: ListView(children: children.sublist(0, half))),
      const SizedBox(width: 16),
      Expanded(child: ListView(children: children.sublist(half))),
    ]),
  );
}

/// The answer sets of this school: each opens its Accuracy page, or the page that fills in the papers.
class AnswerSetsPage extends StatefulWidget {
  const AnswerSetsPage({super.key, required this.call, this.fill});
  final TestCall call;
  final Widget Function(String set)? fill;
  @override
  State<AnswerSetsPage> createState() => _AnswerSetsPageState();
}

class _AnswerSetsPageState extends State<AnswerSetsPage> {
  List<Map<String, dynamic>>? sets;
  String? error;

  @override
  void initState() {
    super.initState();
    widget.call('GET', 'sets').then((v) {
      if (mounted) setState(() => sets = ((v['items'] as List?) ?? const []).cast<Map<String, dynamic>>());
    }, onError: (Object e) {
      if (mounted) setState(() => error = '$e');
    });
  }

  @override
  Widget build(BuildContext context) {
    void open(Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    return Scaffold(
      appBar: AppBar(title: pageName('Accuracy')),
      body: sets == null
          ? Center(child: Text(error ?? 'Loading', key: const Key('loading')))
          : sets!.isEmpty
              ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No answer sets yet. Make one from a paper, then fill in the papers and run marking.', key: Key('noSets'))))
              : ListView(padding: const EdgeInsets.all(16), children: [
                  for (final x in sets!)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: CardList([
                        Item(
                          key: Key('set_${x['id']}'),
                          icon: Icons.fact_check_outlined,
                          title: '${x['title']}',
                          onTap: () => open(AccuracyPage(call: widget.call, set: '${x['id']}')),
                          trailing: widget.fill == null ? null : TextButton(key: Key('fill_${x['id']}'), onPressed: () => open(widget.fill!('${x['id']}')), child: const Text('Fill in papers')),
                        ),
                      ]),
                    ),
                ]),
    );
  }
}

/// Fill in a student's papers by hand-writing and hand them in as scans: one student or the whole class.
class FillPapersPage extends StatefulWidget {
  const FillPapersPage({super.key, required this.call, required this.set, required this.school, this.hand, this.writer});
  final TestCall call;
  final String set;
  final SchoolCtx? school;

  /// For tests: skip loading the font from the app's assets.
  final Hand? hand;

  /// For tests: what hands one student's paper in.
  final Future<void> Function(String student, bool ai)? writer;
  @override
  State<FillPapersPage> createState() => _FillPapersPageState();
}

class _FillPapersPageState extends State<FillPapersPage> {
  List<Map<String, dynamic>> students = [];
  String? one, error;
  bool all = true, ai = false, busy = false, leave = false;
  int done = 0, total = 0;

  @override
  void initState() {
    super.initState();
    widget.call('GET', 'sets/${widget.set}').then((v) {
      if (mounted) setState(() => students = ((v['students'] as List?) ?? const []).cast<Map<String, dynamic>>());
    }, onError: (Object e) {
      if (mounted) setState(() => error = '$e');
    });
  }

  Future<void> _run() async {
    final who = all ? students : students.where((x) => x['student'] == one).toList();
    if (who.isEmpty) return;
    setState(() {
      busy = true;
      error = null;
      done = 0;
      total = who.length;
    });
    try {
      for (final x in who) {
        await (widget.writer?.call('${x['student']}', ai) ?? handIn(widget.call, widget.school, widget.set, '${x['student']}', ai: ai, hand: widget.hand, leaveOutLast: leave));
        if (mounted) setState(() => done++);
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: pageName('Fill in papers')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Text('Each student’s own paper, with their answers written by hand, is handed in like a scan and marked the usual way.'),
          Wrap(spacing: 8, children: [
            ExChip(key: const Key('everyone'), selected: all, onTap: busy ? null : () => setState(() => all = true), label: 'Everyone (${students.length})'),
            ExChip(key: const Key('oneStudent'), selected: !all, onTap: busy ? null : () => setState(() => all = false), label: 'One student'),
          ]),
          if (!all)
            ExSelect<String>(
              key: const Key('pickStudent'),
              label: 'Student',
              showLabel: false,
              value: one,
              hint: 'Pick a student',
              enabled: !busy,
              choices: [for (final x in students) ExChoice('${x['student']}', '${x['name']}')],
              onChanged: (v) => setState(() => one = v),
            ),
          ExSwitchTile(key: const Key('leaveOut'), value: leave, onChanged: busy ? null : (v) => setState(() => leave = v), title: const Text('Leave out the last page'), subtitle: const Text('To see what a paper with a page missing looks like when it is scanned.')),
          ExSwitchTile(key: const Key('aiWords'), value: ai, onChanged: busy ? null : (v) => setState(() => ai = v), title: const Text('Reword answers with AI'), subtitle: const Text('Off by default. When marking AI is on, answers may sound more like a student. It uses one of today’s marking runs for each paper.')),
          const SizedBox(height: 8),
          FilledButton(key: const Key('write'), onPressed: busy || (!all && one == null) ? null : _run, child: Text(busy ? 'Writing…' : 'Write and hand in')),
          if (total > 0) ...[
            const SizedBox(height: 12),
            ExBar(key: const Key('fillProgress'), value: done / total),
            Text(fillWords(done, total), key: const Key('fillWords')),
          ],
          if (error != null) Text(error!, key: const Key('fillError'), style: const TextStyle(color: Color(0xFFB3261E))),
        ]),
      );
}

/// "3 of 30 papers handed in".
String fillWords(int done, int total) => total == 0 ? '' : done >= total ? '$total ${total == 1 ? 'paper' : 'papers'} handed in' : '$done of $total papers handed in';

/// One student's filled-in paper: the paper they would normally get (same questions, versions and QR codes), the answers in
/// handwriting, sent to the school as a scan of that paper.
Future<void> handIn(TestCall call, SchoolCtx? school, String set, String student, {bool ai = false, Hand? hand, bool leaveOutLast = false}) async {
  final s = school!;
  final sheet = await call('GET', 'sets/$set/sheet/$student${ai ? '?words=ai' : ''}');
  final view = await call('GET', 'sets/$set');
  final item = '${view['item']}';
  final store = ContentStore(s.id);
  final answers = ((sheet['answers'] as List?) ?? const []).cast<Map<String, dynamic>>();
  final questions = <PaperQuestion>[];
  for (final a in answers) {
    questions.add(PaperQuestion('${a['question']}', '${a['version']}', null, await store.question('${a['question']}', '${a['version']}')));
  }
  final klass = s.db.value('SELECT s.name FROM placements p JOIN streams s ON s.id = p.stream WHERE p.student = ? AND p."left" IS NULL', [bytesOf(student)]) as String? ?? '';
  final paper = StudentPaper(student: student, name: '${sheet['name']}', number: '${sheet['number']}', klass: klass, questions: questions);
  final font = hand ?? Hand(await handFont(), {for (final a in answers) '$student/${a['question']}': [for (final w in (a['write'] as List)) '$w']}, seed: student.codeUnits.fold(1, (h, c) => (h * 31 + c) & 0x7fffffff));
  final bytes = await buildPapers(PaperInfo(school: s.name, title: '${sheet['title']}', subject: '', item: item), [paper], store, hand: hand == null ? font : Hand(hand.font, {for (final a in answers) '$student/${a['question']}': [for (final w in (a['write'] as List)) '$w']}, seed: hand.seed));
  await api.putScan(s.id, hexOf(newId()), leaveOutLast ? dropLastPage(bytes) : bytes, 'application/pdf', item: item);
}

/// The same PDF without its last page (a paper handed in with a page missing). A paper of one page is left alone. The PDFs the app makes keep
/// their page list in plain text, so the last page is taken out of it without moving anything else.
Uint8List dropLastPage(Uint8List pdf) {
  final text = String.fromCharCodes(pdf);
  final m = RegExp(r'/Kids\[([^\]]*)\]/Count (\d+)').firstMatch(text);
  if (m == null) return pdf;
  final refs = RegExp(r'\d+ 0 R').allMatches(m.group(1)!).toList();
  if (refs.length < 2) return pdf;
  final last = refs.last, base = m.start + '/Kids['.length;
  final out = Uint8List.fromList(pdf);
  for (var i = base + last.start; i < base + last.end; i++) {
    out[i] = 0x20;
  }
  final count = '/Count ${refs.length - 1}'.padRight('/Count ${m.group(2)}'.length);
  final at = m.end - '/Count ${m.group(2)}'.length;
  out.setRange(at, m.end, count.codeUnits);
  return out;
}

class AccuracyPage extends StatefulWidget {
  const AccuracyPage({super.key, required this.call, required this.set, this.run});
  final TestCall call;
  final String set;
  final String? run;
  @override
  State<AccuracyPage> createState() => _AccuracyPageState();
}

class _AccuracyPageState extends State<AccuracyPage> {
  Json? data, limit;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final a = await widget.call('GET', 'sets/${widget.set}/accuracy${widget.run == null ? '' : '?run=${widget.run}'}');
      final l = await widget.call('GET', 'limit');
      if (mounted) setState(() => (data = a, limit = l));
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  Future<void> _wrong(Json q) async {
    final worst = q['worst'] as Json?;
    if (worst == null) return;
    await widget.call('POST', 'flags', {'set': widget.set, 'student': worst['student'], 'question': q['question']});
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final t = data?['totals'] as Json?, qs = ((data?['questions'] as List?) ?? const []).cast<Json>();
    return Scaffold(
      appBar: AppBar(title: pageName('Accuracy'), actions: [
        TextButton(key: const Key('csv'), onPressed: () => widget.call('GET', 'sets/${widget.set}/accuracy.csv'), child: const Text('CSV')),
      ]),
      body: data == null
          ? Center(child: Text(error ?? 'Loading', key: const Key('loading')))
          : (t?['n'] ?? 0) == 0
              ? const Center(child: Text('Nothing marked yet. Hand in the papers, then run marking.', key: Key('empty')))
              : _columns(context, [
                  Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('All answers', style: Theme.of(context).textTheme.titleMedium),
                    Text('Exact: ${percent(t!['exact'] as num)}', key: const Key('exact')),
                    Text('Average difference: ${t['average_difference']} (${leaning(t['average_difference'] as num)})'),
                    Text('Too strict: ${t['too_strict']}, too generous: ${t['too_generous']}'),
                    Text('Unsure: ${percent(t['unsure_rate'] as num)}'),
                    if (limit != null) Text(runsLeftWords(limit!), key: const Key('left')),
                  ]))),
                  Card(child: Padding(padding: const EdgeInsets.all(12), child: Text(tuningNote, key: const Key('note')))),
                  for (final q in qs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: CardList([
                        Item(
                          icon: Icons.help_outline,
                          title: 'Question ${(q['question'] as String).substring(18)}',
                          meta: 'Exact ${percent(q['exact'] as num)}, ${leaning(q['average_difference'] as num)}, unsure ${percent(q['unsure_rate'] as num)}',
                          trailing: TextButton(onPressed: () => _wrong(q), child: const Text('Wrong')),
                        ),
                      ]),
                    ),
                ]),
    );
  }
}
