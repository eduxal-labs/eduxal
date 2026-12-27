// Test tools in the school's menu (owners of a Test school only, see destsFor): Generate, Accuracy and the papers a made-up student
// "writes". Each page talks to the school through a TestCall; the school decides who may use them.

import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../content/paper_pdf.dart';
import '../content/store.dart';
import '../data/ids.dart';
import '../ui/scope.dart';
import 'test_pages.dart';
import 'test_school.dart' as t;

/// The menu page: where Generate and Accuracy are reached.
class TestHubPage extends StatelessWidget {
  const TestHubPage({super.key, this.call, this.grades});

  /// For tests: a stand-in for the school, and the grades to offer.
  final t.TestCall? call;
  final List<MapEntry<String, String>>? grades;

  @override
  Widget build(BuildContext context) {
    final s = School.maybeOf(context);
    final c = call ?? (m, p, [b]) => api.testCall(s!.id, m, p, b);
    final g = grades ?? [for (final r in s!.db.select('SELECT id, name FROM grades ORDER BY name')) MapEntry(hexOf(r['id']), '${r['name']}')];
    void open(Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    return Scaffold(
      appBar: AppBar(title: const Text('Test tools')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Padding(padding: EdgeInsets.only(bottom: 12), child: Text('This is a Test school. Nothing here reaches anyone outside the app.', key: Key('hubNote'))),
        Card(child: ListTile(key: const Key('openGenerate'), title: const Text('Generate'), subtitle: const Text('Made-up teachers, classes, students, marks, attendance and fees'), onTap: () => open(GeneratePage(call: c, grades: g)))),
        Card(child: ListTile(key: const Key('openAccuracy'), title: const Text('Accuracy'), subtitle: const Text('How marking compares with what each made-up student was meant to earn'), onTap: () => open(AnswerSetsPage(call: c, fill: (set) => FillPapersPage(call: c, set: set, school: s))))),
      ]),
    );
  }
}

/// The answer sets of this school: each opens its Accuracy page, or the page that fills in the papers.
class AnswerSetsPage extends StatefulWidget {
  const AnswerSetsPage({super.key, required this.call, this.fill});
  final t.TestCall call;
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
      appBar: AppBar(title: const Text('Accuracy')),
      body: sets == null
          ? Center(child: Text(error ?? 'Loading', key: const Key('loading')))
          : sets!.isEmpty
              ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No answer sets yet. Make one from a paper, then fill in the papers and run marking.', key: Key('noSets'))))
              : ListView(padding: const EdgeInsets.all(16), children: [
                  for (final x in sets!)
                    Card(child: ListTile(
                      key: Key('set_${x['id']}'),
                      title: Text('${x['title']}'),
                      onTap: () => open(AccuracyPage(call: widget.call, set: '${x['id']}')),
                      trailing: widget.fill == null ? null : TextButton(key: Key('fill_${x['id']}'), onPressed: () => open(widget.fill!('${x['id']}')), child: const Text('Fill in papers')),
                    )),
                ]),
    );
  }
}

/// Fill in a student's papers by hand-writing and hand them in as scans: one student or the whole class.
class FillPapersPage extends StatefulWidget {
  const FillPapersPage({super.key, required this.call, required this.set, required this.school, this.hand, this.writer});
  final t.TestCall call;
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
  bool all = true, ai = false, busy = false;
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
        await (widget.writer?.call('${x['student']}', ai) ?? handIn(widget.call, widget.school, widget.set, '${x['student']}', ai: ai, hand: widget.hand));
        if (mounted) setState(() => done++);
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Fill in papers')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Text('Each student’s own paper, with their answers written by hand, is handed in like a scan and marked the usual way.'),
          Wrap(spacing: 8, children: [
            ChoiceChip(key: const Key('everyone'), selected: all, onSelected: busy ? null : (_) => setState(() => all = true), label: Text('Everyone (${students.length})')),
            ChoiceChip(key: const Key('oneStudent'), selected: !all, onSelected: busy ? null : (_) => setState(() => all = false), label: const Text('One student')),
          ]),
          if (!all)
            DropdownButton<String>(
              key: const Key('pickStudent'),
              isExpanded: true,
              value: one,
              hint: const Text('Pick a student'),
              items: [for (final x in students) DropdownMenuItem(value: '${x['student']}', child: Text('${x['name']}'))],
              onChanged: busy ? null : (v) => setState(() => one = v),
            ),
          SwitchListTile(key: const Key('aiWords'), value: ai, onChanged: busy ? null : (v) => setState(() => ai = v), title: const Text('Reword answers with AI'), subtitle: const Text('Off by default. When marking AI is on, answers may sound more like a student. It uses one of today’s marking runs for each paper.')),
          const SizedBox(height: 8),
          FilledButton(key: const Key('write'), onPressed: busy || (!all && one == null) ? null : _run, child: Text(busy ? 'Writing…' : 'Write and hand in')),
          if (total > 0) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(key: const Key('fillProgress'), value: done / total),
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
Future<void> handIn(t.TestCall call, SchoolCtx? school, String set, String student, {bool ai = false, Hand? hand}) async {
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
  await api.putScan(s.id, hexOf(newId()), bytes, 'application/pdf', item: item);
}

