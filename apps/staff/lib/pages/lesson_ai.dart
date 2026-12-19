// AI checks on the lesson page and "Try marking" on a question (a small local version of the pieces in
// dashboard/src/pages/ai.tsx; the full run view is the AI runs page at /ai/<id>). Runs are on the Gemini
// Decisions API: yes/no, level and choice answers with a confidence, never text.

import 'dart:async';
import 'dart:convert';

import 'package:eduxal_core/eduxal_core.dart';
import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../session.dart';
import 'content_doc.dart';
import 'content_widgets.dart';

const _jobKind = <int, String>{0: 'Lesson check', 1: 'Question check', 2: 'Marking trial'};
const _jobIcon = <int, IconData>{0: Icons.menu_book_outlined, 1: Icons.layers_outlined, 2: Icons.check};
const _jobStatus = <int, Label>{0: ('Queued', Tone.off), 1: ('Running', Tone.wait), 2: ('Done', Tone.ok), 3: ('Failed', Tone.bad)};

bool _cancelled(Json j) => j.i('status') == 3 && j.s('error') == 'cancelled';
bool _active(Json j) => j.i('status') < 2;
Label _statusOf(Json j) => _cancelled(j) ? ('Cancelled', Tone.off) : label(_jobStatus, j.i('status'));

/// jobs.cost is micro-USD: 175 -> "$0.00018", 1_250_000 -> "$1.25".
String usd(int micro) {
  final v = micro / 1e6;
  if (v == 0 || v >= 0.01) return '\$${v.toStringAsFixed(2)}';
  return '\$${v.toStringAsPrecision(2)}';
}

class LessonAi extends StatefulWidget {
  const LessonAi({super.key, required this.lesson, required this.chain});
  final String lesson;
  final List<Place> chain;
  @override
  State<LessonAi> createState() => _LessonAiState();
}

class _LessonAiState extends State<LessonAi> {
  List<Json> _items = [];
  bool _more = false;
  late bool _loading = _mayList;
  Object? _error;
  int? _starting;
  Timer? _poll;

  bool get _mayStart => session.can('jobs', 'start AI run', widget.chain);
  bool get _mayList => session.canAny('jobs', 'view');

  @override
  void initState() {
    super.initState();
    _load();
    // Runs still queued or running are polled every 3 s.
    _poll = Timer.periodic(const Duration(seconds: 3), (_) => _refreshActive());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (!_mayList) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await api.jobs(lesson: widget.lesson, limit: 10);
      if (mounted) {
        setState(() {
          _items = r.list('items');
          _more = r.s('next') != null;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  bool _polling = false;
  Future<void> _refreshActive() async {
    final live = _items.where(_active).take(10).toList();
    if (live.isEmpty || _polling) return;
    _polling = true;
    try {
      final fresh = await Future.wait(live.map((j) => api.job(j.str('id')).then<Json?>((x) => x, onError: (_) => null)));
      final byId = {for (final x in fresh.whereType<Json>()) x.str('id'): x};
      if (mounted) setState(() => _items = [for (final j in _items) byId[j.str('id')] ?? j]);
    } finally {
      _polling = false;
    }
  }

  Future<void> _start(int kind) async {
    if (_starting != null) return;
    setState(() => _starting = kind);
    try {
      final j = await api.startJob(widget.lesson, kind);
      setState(() => _items = [j, ..._items.where((x) => x.str('id') != j.str('id'))]);
      toast(kind == 0 ? 'Lesson check started' : 'Question check started');
    } catch (e) {
      toastError(e);
    } finally {
      if (mounted) setState(() => _starting = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Check with AI', style: Ex.heading(size: 16)),
        const SizedBox(height: 4),
        Text(
          'Gemini answers yes, no or a level for each check, with how sure it is. It reads the latest saved version. Each run costs a fraction of a cent.',
          style: Ex.mutedSmall,
        ),
        const SizedBox(height: 10),
        if (_mayStart)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _starting != null ? null : () => _start(0),
                icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                label: Text(_starting == 0 ? 'Starting…' : 'Check the lesson'),
              ),
              OutlinedButton.icon(
                onPressed: _starting != null ? null : () => _start(1),
                icon: const Icon(Icons.layers_outlined, size: 18),
                label: Text(_starting == 1 ? 'Starting…' : 'Check the questions'),
              ),
            ],
          )
        else
          Text('You can read runs here but not start them.', style: Ex.mutedSmall),
        SectionTitle(
          'Recent runs',
          trailing: _mayList && _items.isNotEmpty
              ? TextButton(onPressed: () => context.go('/ai?lesson=${widget.lesson}'), child: const Text('All runs on this lesson'))
              : null,
        ),
        if (_error != null)
          ErrorState(error: _error, retry: _load)
        else if (_loading)
          const Skeleton(rows: 3, height: 64)
        else if (_items.isEmpty)
          EmptyState(
            icon: Icons.auto_awesome_outlined,
            title: 'No runs yet',
            body: _mayStart
                ? 'Check the lesson or its questions with the buttons above. Try marking a sample answer from a question.'
                : 'Nobody has checked this lesson with AI yet.',
          )
        else ...[
          for (final j in _items) _JobRow(job: j),
          if (_more)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: OutlinedButton(onPressed: () => context.go('/ai?lesson=${widget.lesson}'), child: const Text('See every run')),
            ),
        ],
      ],
    );
  }
}

/// A run in a list; opens the full run on the AI runs page.
class _JobRow extends StatelessWidget {
  const _JobRow({required this.job});
  final Json job;
  @override
  Widget build(BuildContext context) {
    final j = job;
    final failed = j.i('status') == 3 && !_cancelled(j);
    final err = failed && j.str('error').isNotEmpty ? ' · ${j.str('error')}' : '';
    return LineTile(
      onTap: () => context.go('/ai/${j.str('id')}'),
      leading: ToneIcon(_jobIcon[j.i('kind')] ?? Icons.auto_awesome_outlined, tone: failed ? Tone.bad : Tone.info),
      title: Text(_jobKind[j.i('kind')] ?? 'Run'),
      subtitle: Text('${j.s('staff_name') ?? 'Someone'} · ${ago(j.n('created'))}$err'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isWide(context) && j['cost'] != null) ...[Text(usd(j.i('cost')), style: Ex.mutedSmall), const SizedBox(width: 10)],
          StatusChip(_statusOf(j)),
          if (isWide(context)) const Icon(Icons.chevron_right, color: Ex.faint),
        ],
      ),
    );
  }
}

// ---------- "Try marking" on a question ----------

Future<void> tryMarking(BuildContext context, Json question) => openSheet<void>(context, builder: (_) => _TryMarking(question: question));

class _TryMarking extends StatefulWidget {
  const _TryMarking({required this.question});
  final Json question;
  @override
  State<_TryMarking> createState() => _TryMarkingState();
}

class _TryMarkingState extends State<_TryMarking> {
  bool _photo = false;
  final _answer = TextEditingController();
  PlatformFile? _file;
  bool _busy = false;
  String _error = '';
  Json? _result;
  late bool _wasText;

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  bool get _ready => _photo ? _file?.bytes != null : _answer.text.trim().isNotEmpty;

  Future<void> _pick() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
    if (r != null && r.files.isNotEmpty && mounted) setState(() => _file = r.files.first);
  }

  Future<void> _mark() async {
    if (!_ready || _busy) return;
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      // Photos are sent as picked (the web app scales them down first; phones' pickers already compress).
      final ext = (_file?.extension ?? 'jpeg').toLowerCase();
      final body = _photo ? {'image': base64Encode(_file!.bytes!), 'mime': 'image/${ext == 'jpg' ? 'jpeg' : ext}'} : {'answer': _answer.text.trim()};
      final j = await api.mark(widget.question.str('id'), body);
      _wasText = !_photo;
      if (j.i('status') == 3) {
        _error = 'Marking failed: ${(j.s('error') ?? 'no reason given').replaceAll(RegExp(r'\.+$'), '')}. Try again in a moment.';
      } else {
        _result = j;
      }
    } catch (e) {
      _error = errorText(e);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.question;
    final r = _result;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetHead('Try marking', onClose: _busy ? null : () => Navigator.of(context).pop()),
          if (r != null) ...[
            Text(
              "Marked against this question's marking scheme (${marksText(q.i('marks'))}), the way school scans will be. "
              '${n(r.i('input'))} input tokens, ${usd(r.i('cost'))}.',
              style: Ex.text(size: 14, color: Ex.muted, height: 1.45),
            ),
            const SizedBox(height: 14),
            MarkingResult(result: r.obj('result') ?? const {}, showAnswer: _wasText),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton(onPressed: () => setState(() => _result = null), child: const Text('Try another answer')),
                FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Done')),
              ],
            ),
          ] else ...[
            Text(
              'Mark a sample answer with Gemini, using the latest version of this question and its marking scheme. Type an answer, or upload a photo of a handwritten one.',
              style: Ex.text(size: 14, color: Ex.muted, height: 1.45),
            ),
            const SizedBox(height: 12),
            FilterTabs<bool>(value: _photo, options: const [(false, 'Type it', null), (true, 'Photo', null)], onChanged: (v) => setState(() => _photo = v)),
            const SizedBox(height: 12),
            if (!_photo)
              TextField(
                controller: _answer,
                minLines: 6,
                maxLines: 12,
                maxLength: 20000,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: "Learner's answer",
                  hintText: 'Write the answer as a learner would…',
                  alignLabelWithHint: true,
                  counterText: '',
                ),
              )
            else ...[
              Text('Photo of the written answer', style: Ex.text(size: 13.5, weight: FontWeight.w600)),
              const SizedBox(height: 6),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _pick,
                    icon: const Icon(Icons.photo_camera_outlined, size: 18),
                    label: Text(_file == null ? 'Choose a photo' : 'Choose another'),
                  ),
                  const SizedBox(width: 10),
                  if (_file != null)
                    Expanded(
                      child: Text(_file!.name, style: Ex.mutedSmall, overflow: TextOverflow.ellipsis),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text('JPEG, PNG or a phone photo. The photo is not kept.', style: Ex.text(size: 12.5, color: Ex.muted)),
              if (_file?.bytes != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.memory(_file!.bytes!, height: 220, fit: BoxFit.contain, semanticLabel: 'The answer to mark'),
                  ),
                ),
            ],
            if (_error.isNotEmpty) FormError(_error),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: const Text('Cancel')),
                FilledButton.icon(
                  onPressed: _busy || !_ready ? null : _mark,
                  icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                  label: Text(_busy ? 'Marking…' : 'Mark it'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Marks given, each marking point earned or not, and how sure Gemini was.
class MarkingResult extends StatelessWidget {
  const MarkingResult({super.key, required this.result, this.showAnswer = true});
  final Json result;
  final bool showAnswer;

  static final _point = RegExp(r'^Does the answer earn this marking point:\s*');

  @override
  Widget build(BuildContext context) {
    final answers = result.obj('answers') ?? const <String, dynamic>{};
    final qs = result.obj('request')?.obj('questions') ?? const <String, dynamic>{};
    final marks = answers['marks'] is Map ? (answers['marks'] as Map).cast<String, dynamic>() : null;
    final mq = qs['marks'] is Map ? (qs['marks'] as Map).cast<String, dynamic>() : null;
    // A "score" question's criteria are 0..max.
    final criteria = mq?['criteria'];
    final max = mq?['type'] == 'score' && criteria is List ? criteria.length - 1 : null;
    final points = {...qs.keys, ...answers.keys}.where((k) => RegExp(r'^point_\d+$').hasMatch(k)).toList()
      ..sort((a, b) => int.parse(a.substring(6)).compareTo(int.parse(b.substring(6))));
    final input = result.obj('request')?['input'];
    final learner = input is List ? input.skip(1).whereType<Map>().map((m) => m.cast<String, dynamic>()).toList() : <Json>[];
    final score = marks?['score'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: score is num ? n(score) : '—',
                    style: Ex.heading(size: 34, weight: FontWeight.w800),
                  ),
                  if (max != null)
                    TextSpan(
                      text: ' / ${n(max)}',
                      style: Ex.heading(size: 20, color: Ex.muted),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(max != null ? 'mark${max == 1 ? '' : 's'}' : 'Marks', style: Ex.strong),
                  _Confidence(marks?['confidence']),
                ],
              ),
            ),
          ],
        ),
        if (points.isNotEmpty) ...[const SectionTitle('Marking points'), for (final k in points) _pointRow(k, qs, answers)],
        if (showAnswer && learner.isNotEmpty) ...[
          const SectionTitle('The answer marked'),
          for (final b in learner)
            b['type'] == 'text'
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: SelectableText(b.str('text'), style: Ex.text(height: 1.5)),
                  )
                : Text('A photo (${b.s('mime_type') ?? 'image'}); photos are not kept.', style: Ex.mutedSmall),
        ],
      ],
    );
  }

  Widget _pointRow(String k, Json qs, Json answers) {
    final a = answers[k] is Map ? (answers[k] as Map).cast<String, dynamic>() : null;
    final earned = a?['noul'];
    final q = qs[k] is Map ? (qs[k] as Map).cast<String, dynamic>() : null;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Ex.line2)),
      ),
      child: Row(
        children: [
          ToneIcon(
            earned == true
                ? Icons.check
                : earned == false
                ? Icons.close
                : Icons.info_outline,
            tone: earned == true
                ? Tone.ok
                : earned == false
                ? Tone.bad
                : Tone.off,
            size: 28,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text((q?.s('instructions') ?? k).replaceFirst(_point, ''), style: Ex.text(size: 14)),
                Text(
                  earned == true
                      ? 'Earned'
                      : earned == false
                      ? 'Not earned'
                      : 'No answer',
                  style: Ex.mutedSmall,
                ),
              ],
            ),
          ),
          _Confidence(a?['confidence']),
        ],
      ),
    );
  }
}

class _Confidence extends StatelessWidget {
  const _Confidence(this.value);
  final Object? value;
  @override
  Widget build(BuildContext context) {
    final v = value;
    if (v is! num) return Text('—', style: Ex.mutedSmall);
    final pct = (v.clamp(0, 1) * 100).round();
    return Tooltip(
      message: 'Confidence $pct%',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 60,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(value: pct / 100, minHeight: 5),
            ),
          ),
          const SizedBox(width: 6),
          Text('$pct% sure', style: Ex.mutedSmall),
        ],
      ),
    );
  }
}
