// The Generate page and the Accuracy page of a Test school. They talk to the school through a TestCall, so a screen test can
// stand in for the server. Phone: one column. Desktop: two.
import 'package:material_ui/material_ui.dart';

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

class GeneratePage extends StatefulWidget {
  const GeneratePage({super.key, required this.call, required this.grades});
  final TestCall call;

  /// The grades of the school's curriculum: id and name.
  final List<MapEntry<String, String>> grades;
  @override
  State<GeneratePage> createState() => _GeneratePageState();
}

class _GeneratePageState extends State<GeneratePage> {
  final choices = GenChoices();
  Json? run, preview, step;
  int rows = 0;
  bool busy = false, making = false, amounts = false, loaded = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    making = false; // the server keeps the place: coming back shows Resume
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final s = await widget.call('GET', 'generate');
      if (!mounted) return;
      setState(() {
        run = s['run'] as Json?;
        rows = (s['rows'] as num?)?.toInt() ?? 0;
        loaded = true;
        // a run left half way: its place is on the server
        if (!making && run != null && run!['step'] != null) step = {...?step, ...run!};
      });
    } catch (e) {
      if (mounted) setState(() => (error = '$e', loaded = true));
    }
  }

  Future<void> _do(Future<void> Function() f) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await f();
    } catch (e) {
      if (mounted) setState(() => error = isNoCurriculum(e) ? noCurriculumWords : '$e');
    }
    if (mounted) setState(() => busy = false);
  }

  /// [custom]: the amounts chosen by hand; otherwise {} and the server's defaults, which fill the whole school.
  Json _body(bool custom) => custom ? choices.toJson() : const {};

  Future<void> _preview({bool custom = false}) => _do(() async {
        if (custom && choices.grades.isEmpty && widget.grades.isNotEmpty) choices.grades = [widget.grades.first.key];
        final p = await widget.call('POST', 'generate/preview', _body(custom));
        setState(() {
          preview = p;
          _custom = custom;
        });
      });

  bool _custom = false;

  /// Batches until done, stopped or failed; the server keeps the place, so it can be stopped and picked up again.
  Future<void> _start() => _do(() async {
        await widget.call('POST', 'generate/start', _body(_custom));
        await _go();
      });

  Future<void> _go() async {
    setState(() => making = true);
    while (making && mounted) {
      final s = await widget.call('POST', 'generate/step');
      if (mounted) setState(() => step = s);
      await _load();
      if ((s['status'] as num?)?.toInt() != 0) break;
    }
    if (mounted) setState(() => making = false);
  }

  Future<void> _stop() async {
    setState(() => making = false);
    await _do(() async {
      await widget.call('POST', 'generate/stop');
      await _load();
    });
  }

  Future<void> _resume() => _do(() async {
        // stopped: the server picks up again; still marked as making (the page was left): just carry on
        if ((run?['status'] as num?)?.toInt() == 2) await widget.call('POST', 'generate/resume');
        await _go();
      });

  Future<void> _clear() => _do(() async {
        Json r;
        do {
          r = await widget.call('POST', 'generate/clear');
        } while ((r['left'] as num?)?.toInt() != 0);
        setState(() => (preview = null, step = null));
        await _load();
      });

  Widget _number(String name, String label) => Row(children: [
        Expanded(child: Text(label)),
        IconButton(key: Key('less_$name'), icon: const Icon(Icons.remove), onPressed: busy ? null : () => setState(() => choices.set(name, choices.get(name) - 1))),
        SizedBox(width: 36, child: Center(child: Text('${choices.get(name)}', key: Key('value_$name')))),
        IconButton(key: Key('more_$name'), icon: const Icon(Icons.add), onPressed: busy ? null : () => setState(() => choices.set(name, choices.get(name) + 1))),
      ]);

  Widget _switch(String name, String label, bool value, void Function(bool) set) =>
      SwitchListTile(key: Key('switch_$name'), contentPadding: EdgeInsets.zero, value: value, onChanged: busy ? null : (v) => setState(() => set(v)), title: Text(label));

  @override
  Widget build(BuildContext context) {
    final status = (run?['status'] as num?)?.toInt();
    final has = run != null && rows > 0;
    final done = !making && status == 1;
    final unfinished = !making && run != null && (status == 2 || status == 0);
    final fraction = stepFraction(step);
    final needs = preview == null ? const <String>[] : previewNeeds(preview!);
    final ready = preview == null || previewReady(preview!);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Generate')),
      body: _columns(context, [
        Card(child: Padding(padding: const EdgeInsets.all(12), child: Text('Made-up people and records, only in this Test school. They cannot sign in and nothing is ever sent to them.', style: theme.textTheme.bodyMedium))),
        if (error != null) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(error!, key: const Key('error'), style: TextStyle(color: theme.colorScheme.error))),
        if (loaded && !has && run == null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Nothing generated yet.', key: Key('empty')),
                const SizedBox(height: 8),
                Wrap(spacing: 8, children: [
                  FilledButton(key: const Key('fill'), onPressed: busy ? null : () => _preview(), child: const Text('Fill this school')),
                  OutlinedButton(key: const Key('amounts'), onPressed: busy ? null : () => setState(() => amounts = !amounts), child: const Text('Choose amounts')),
                ]),
              ]),
            ),
          ),
        if (amounts && run == null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Choose amounts', style: theme.textTheme.titleMedium),
                _number('teachers', 'Teachers'),
                _number('perClass', 'Students per class'),
                _number('guardians', 'Guardians each'),
                _number('streams', 'Streams per grade'),
                _number('subjects', 'Subjects'),
                _number('terms', 'Terms'),
                _number('days', 'Attendance days'),
                _number('assessments', 'Assessments per subject'),
                _number('fees', 'Fees'),
                _number('paid', 'Paid (percent)'),
                _switch('staff', 'Staff', choices.staff, (v) => choices.staff = v),
                _switch('timetable', 'Timetable', choices.timetable, (v) => choices.timetable = v),
                _switch('work', 'Work', choices.work, (v) => choices.work = v),
                _switch('records', 'Records', choices.records, (v) => choices.records = v),
                const SizedBox(height: 8),
                OutlinedButton(key: const Key('preview'), onPressed: busy ? null : () => _preview(custom: true), child: const Text('Preview')),
              ]),
            ),
          ),
        if (preview != null && run == null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('This will make', style: theme.textTheme.titleMedium),
                for (final l in previewLines(preview!)) Text(l),
                if (!ready) ...[
                  const SizedBox(height: 8),
                  for (final n in needs) Text(n),
                  if (needs.isEmpty) const Text('This school is not ready to be filled yet.', key: Key('need')),
                ],
                const SizedBox(height: 8),
                Wrap(spacing: 8, children: [
                  FilledButton(key: const Key('start'), onPressed: busy || !ready || has ? null : _start, child: const Text('Make it')),
                  OutlinedButton(key: const Key('cancel'), onPressed: busy ? null : () => setState(() => preview = null), child: const Text('Cancel')),
                ]),
              ]),
            ),
          ),
        if (run != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(done ? 'Done' : 'Progress', style: theme.textTheme.titleMedium),
                if (done && preview != null) ...[for (final l in previewLines(preview!)) Text(l)],
                Text(
                  done
                      ? 'Made $rows rows'
                      : fraction != null
                          ? '${step!['label'] ?? runWord(run)}: ${(step!['step'] as num).toInt()} of ${(step!['total'] as num).toInt()}'
                          : '${runWord(run)}: $rows rows made',
                  key: const Key('progress'),
                ),
                if (making || unfinished || (fraction != null && !done)) Padding(padding: const EdgeInsets.only(top: 8), child: LinearProgressIndicator(key: const Key('bar'), value: making ? fraction : (fraction ?? 0))),
                const SizedBox(height: 8),
                Wrap(spacing: 8, children: [
                  if (making) OutlinedButton(key: const Key('stop'), onPressed: _stop, child: const Text('Stop')),
                  if (unfinished) FilledButton(key: const Key('resume'), onPressed: busy ? null : _resume, child: const Text('Resume')),
                  if (!making && rows > 0) OutlinedButton(key: const Key('clear'), onPressed: busy ? null : _clear, child: const Text('Clear')),
                ]),
              ]),
            ),
          ),
      ]),
    );
  }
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
      appBar: AppBar(title: const Text('Accuracy'), actions: [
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
                    Card(child: ListTile(
                      title: Text('Question ${(q['question'] as String).substring(18)}'),
                      subtitle: Text('Exact ${percent(q['exact'] as num)}, ${leaning(q['average_difference'] as num)}, unsure ${percent(q['unsure_rate'] as num)}'),
                      trailing: TextButton(onPressed: () => _wrong(q), child: const Text('Wrong')),
                    )),
                ]),
    );
  }
}
