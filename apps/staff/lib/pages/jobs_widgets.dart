// AI runs, shared by the AI runs page and the lesson page: labels and formatting, the run row, the run
// detail (result as a scorecard, a per-question table or marks, raw JSON, cancel and retry), the lesson's
// "AI checks" tab and the "Try marking" form of a question. Runs are on the Gemini Decisions API:
// yes/no, level and choice answers with a confidence, never text.
//
// Public API for other pages:
//   LessonAi(lesson:, chain:)               the lesson's "AI checks" tab body (start checks, recent runs)
//   openTryMarking(context, question)       "Try marking" a sample answer (typed, or a photo) for a question
//   openJob(context, id, inLesson: true)    a run's detail as a side panel / full page
//   JobDetailView, JobRow, JobChip, MarkingResult, JobResultView, usd(), duration(), jobKind, lessonWhere()

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:eduxal_core/eduxal_core.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../session.dart';
import 'billing_kit.dart';

// ---------- labels and formatting ----------

const jobKind = <int, Label>{0: ('Lesson check', Tone.info), 1: ('Question check', Tone.info), 2: ('Marking trial', Tone.off)};
const jobKindIcon = <int, IconData>{0: Icons.menu_book_outlined, 1: Icons.layers_outlined, 2: Icons.check};
const _status = <int, Label>{0: ('Queued', Tone.off), 1: ('Running', Tone.wait), 2: ('Done', Tone.ok), 3: ('Failed', Tone.bad)};

bool isCancelled(Json j) => j.i('status') == 3 && j.s('error') == 'cancelled';
Label jobStatusLabel(Json j) => isCancelled(j) ? ('Cancelled', Tone.off) : label(_status, j.n('status'));
bool isActive(Json j) => j.i('status') < 2;

/// jobs.cost is micro-USD: 175 -> "$0.00018", 1250000 -> "$1.25".
String usd(int micro) {
  final v = micro / 1e6;
  if (v == 0 || v >= 0.01) return '\$${v.toStringAsFixed(2).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',')}';
  var s = v.toStringAsPrecision(2);
  if (s.contains('.')) s = s.replaceFirst(RegExp(r'0+$'), '');
  return '\$$s';
}

/// "0.8 s", "42 s", "3 min 5 s".
String duration(int? ms) {
  if (ms == null || ms < 0) return '—';
  if (ms < 10000) return '${(ms / 1000).toStringAsFixed(1)} s';
  final s = (ms / 1000).round();
  return s < 60 ? '$s s' : '${s ~/ 60} min${s % 60 != 0 ? ' ${s % 60} s' : ''}';
}

int? took(Json j, [int? now]) {
  final f = j.n('finished');
  if (f != null && f != 0) return f - j.i('created');
  return isActive(j) ? (now ?? DateTime.now().millisecondsSinceEpoch) - j.i('created') : null;
}

bool get _visible {
  final s = WidgetsBinding.instance.lifecycleState;
  return s == null || s == AppLifecycleState.resumed;
}

/// Calls fn every `period` while the app is in front. Cancel the returned timer in dispose.
Timer every(Duration period, void Function() fn) => Timer.periodic(period, (_) {
  if (_visible) fn();
});

/// Rebuilds every second while `on`, for the durations of running jobs.
class Ticking extends StatefulWidget {
  const Ticking({super.key, required this.on, required this.builder});
  final bool on;
  final Widget Function(BuildContext context, int now) builder;
  @override
  State<Ticking> createState() => _TickingState();
}

class _TickingState extends State<Ticking> {
  Timer? _t;
  void _sync() {
    if (widget.on && _t == null) _t = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
    if (!widget.on) {
      _t?.cancel();
      _t = null;
    }
  }

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant Ticking old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, DateTime.now().millisecondsSinceEpoch);
}

class _Spin extends StatelessWidget {
  const _Spin({this.size = 12, this.color});
  final double size;
  final Color? color;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CircularProgressIndicator(strokeWidth: 2, color: color),
  );
}

class JobChip extends StatelessWidget {
  const JobChip(this.job, {super.key});
  final Json job;
  @override
  Widget build(BuildContext context) {
    final l = jobStatusLabel(job);
    if (!isActive(job)) return StatusChip(l);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: l.$2.bg, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Spin(size: 10, color: l.$2.fg),
          const SizedBox(width: 5),
          Text(
            l.$1,
            style: Ex.text(size: 12, weight: FontWeight.w600, color: l.$2.fg),
          ),
        ],
      ),
    );
  }
}

// ---------- where a lesson is ----------

typedef LessonWhere = ({String href, List<Place> chain});
const _levelScopes = [0, 1, 2, 6, 7];
final _wheres = <String, Future<LessonWhere>>{};

/// The lesson's address in the curriculum and its permission chain (looked up once).
Future<LessonWhere> lessonWhere(String lesson) => _wheres.putIfAbsent(lesson, () {
  final f = api.node('lessons', lesson).then<LessonWhere>((node) {
    final path = node.list('path').where((x) => _levelScopes.contains(x.i('scope'))).toList();
    return (href: '/curriculum/${path.map((x) => x.str('object')).join('/')}', chain: [for (final x in path) (scope: x.i('scope'), object: x.str('object'))]);
  });
  f.catchError((Object _) {
    _wheres.remove(lesson);
    return (href: '', chain: <Place>[]);
  });
  return f;
});

/// Goes to the lesson (plus `suffix`, e.g. `?tab=questions&q=<id>`), resolving its path on tap.
Future<void> goToLesson(BuildContext context, String lesson, [String suffix = '']) async {
  try {
    final w = await lessonWhere(lesson);
    if (context.mounted) context.go(w.href + suffix);
  } catch (e) {
    toastError(e);
  }
}

class _Link extends StatelessWidget {
  const _Link(this.text, {required this.onTap});
  final String text;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Text(
      text,
      style: Ex.text(size: 13.5).copyWith(color: Ex.tealInk, decoration: TextDecoration.underline, decorationColor: Ex.tealInk.withValues(alpha: 0.4)),
    ),
  );
}

// ---------- a run in a list ----------

class _KindIcon extends StatelessWidget {
  const _KindIcon(this.job, {this.size = 36});
  final Json job;
  final double size;
  @override
  Widget build(BuildContext context) {
    final failed = job.i('status') == 3 && !isCancelled(job);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: failed ? Ex.redSoft : Ex.infoSoft, borderRadius: BorderRadius.circular(size * 0.28)),
      child: Icon(jobKindIcon[job.i('kind')] ?? Icons.auto_awesome_outlined, size: size * 0.5, color: failed ? Ex.redInk : Ex.ink2),
    );
  }
}

class JobRow extends StatelessWidget {
  const JobRow({super.key, required this.job, this.selected = false, this.showLesson = true, required this.onTap});
  final Json job;
  final bool selected;
  final bool showLesson;
  final VoidCallback onTap;
  @override
  // The numbers sit in columns on the right when the row has room (as the web), under the name when it has not.
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) => _build(context, box.maxWidth >= 720));

  Widget _build(BuildContext context, bool wide) {
    final j = job;
    final failed = j.i('status') == 3 && !isCancelled(j) && j.str('error').isNotEmpty;
    // As the web's .ai-nums: chip, tokens, cost and duration in fixed columns, numbers right-aligned.
    Widget num(String tip, String text, {IconData? icon, Color? color}) => Tooltip(
      message: tip,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          if (icon != null) Icon(icon, size: 14, color: Ex.faint),
          Text(text, style: Ex.text(size: 13.5, color: color ?? Ex.ink)),
        ],
      ),
    );
    final nums = Ticking(
      on: isActive(j),
      builder: (c, now) {
        final cells = [
          num('Input tokens', n(j.i('input')), icon: LucideIcons.layers),
          num('Cost', usd(j.i('cost'))),
          num('Duration', duration(took(j, now)), icon: LucideIcons.clock, color: Ex.muted),
        ];
        if (!wide) return Wrap(spacing: 14, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [JobChip(j), ...cells]);
        return Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            SizedBox(
              width: 112,
              child: Align(alignment: Alignment.centerLeft, child: JobChip(j)),
            ),
            for (final (i, w) in [(0, 92.0), (1, 80.0), (2, 80.0)])
              SizedBox(
                width: w,
                child: Align(alignment: Alignment.centerRight, child: cells[i]),
              ),
          ],
        );
      },
    );
    return LineTile(
      selected: selected,
      onTap: onTap,
      leading: _KindIcon(j),
      title: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: jobKind[j.i('kind')]?.$1 ?? 'Run'),
            if (showLesson) ...[
              TextSpan(
                text: ' · ',
                style: Ex.text(size: 15, weight: FontWeight.w500, color: Ex.muted),
              ),
              TextSpan(
                text: j.str('lesson_name'),
                style: Ex.text(size: 15, weight: FontWeight.w400, color: Ex.ink),
              ),
            ],
          ],
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '${j.s('staff_name') ?? 'Someone'} · ${ago(j.n('created'))}'),
                if (failed)
                  TextSpan(
                    text: ' · ${j.str('error')}',
                    style: const TextStyle(color: Ex.redInk),
                  ),
              ],
            ),
          ),
          if (!wide) Padding(padding: const EdgeInsets.only(top: 10), child: nums),
        ],
      ),
      trailing: wide ? nums : null,
    );
  }
}

// ---------- reading answers ----------

int? _pct(Object? c) => c is num ? (c.clamp(0, 1) * 100).round() : null;

class Confidence extends StatelessWidget {
  const Confidence(this.value, {super.key});
  final Object? value;
  @override
  Widget build(BuildContext context) {
    final p = _pct(value);
    if (p == null) return Text('—', style: Ex.mutedSmall);
    return Semantics(
      label: 'Confidence $p percent',
      child: Tooltip(
        message: 'Confidence $p%',
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 64,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(value: p / 100, minHeight: 6, color: Ex.ink2, backgroundColor: Ex.line2),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 62,
              child: Text('$p% sure', style: Ex.text(size: 12.5, color: Ex.muted)),
            ),
          ],
        ),
      ),
    );
  }
}

typedef _Reading = ({String text, Tone tone, double? ratio});

/// What an answer says, in words, with a tone: yes/no, a level of the criteria, or a choice.
_Reading _read(Json? a, Json? q, {bool invert = false}) {
  if (a == null) return (text: 'No answer', tone: Tone.off, ratio: null);
  final noul = a['noul'];
  if (noul is bool) return (text: noul ? 'Yes' : 'No', tone: noul ? Tone.ok : Tone.bad, ratio: null);
  final score = a['score'];
  if (score is num) {
    final criteria = q?['criteria'] is List ? (q!['criteria'] as List).map((e) => '$e').toList() : <String>[];
    final max = math.max(criteria.length - 1, 1);
    final ratio = (score / max).clamp(0.0, 1.0).toDouble();
    final idx = score.toInt();
    final text = a.s('legend') ?? (idx >= 0 && idx < criteria.length ? criteria[idx] : '${n(score)} of $max');
    final r = invert ? 1 - ratio : ratio;
    return (
      text: text,
      tone: invert
          ? Tone.info
          : r >= 0.75
          ? Tone.ok
          : r >= 0.5
          ? Tone.wait
          : Tone.bad,
      ratio: ratio,
    );
  }
  final choice = a['choice'];
  if (choice is String) {
    final crit = q?['criteria'];
    final l = q?['type'] == 'choice' && crit is Map ? crit[choice] : null;
    return (text: l != null ? '$choice: $l' : choice, tone: Tone.info, ratio: null);
  }
  return (text: 'Unreadable answer', tone: Tone.off, ratio: null);
}

class _Verdict extends StatelessWidget {
  const _Verdict(this.r, {this.small = false});
  final _Reading r;
  final bool small;
  @override
  Widget build(BuildContext context) => Text(
    r.text,
    style: Ex.text(size: small ? 13.5 : 15.5, weight: FontWeight.w700, color: r.tone.fg == Ex.muted ? Ex.muted : r.tone.fg),
  );
}

Json _answers(Json result) => result.obj('answers') ?? {};
Json _questions(Json result) => result.obj('request')?.obj('questions') ?? {};

const _lessonChecks = [('accurate', 'Accurate'), ('complete', 'Covers its outcomes'), ('level', 'Right level'), ('clarity', 'Clear')];

class _LessonScorecard extends StatelessWidget {
  const _LessonScorecard(this.result);
  final Json result;
  @override
  Widget build(BuildContext context) {
    final answers = _answers(result), qs = _questions(result);
    final rows = [
      ..._lessonChecks.where((c) => answers.containsKey(c.$1) || qs.containsKey(c.$1)),
      for (final k in answers.keys)
        if (!_lessonChecks.any((c) => c.$1 == k)) (k, k),
    ];
    return Column(
      children: [
        for (final (k, title) in rows)
          () {
            final r = _read(answers.obj(k), qs.obj(k));
            final instructions = qs.obj(k)?.s('instructions');
            return LineRow(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: Ex.mutedSmall),
                      const SizedBox(height: 2),
                      _Verdict(r),
                      if (r.ratio != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: SizedBox(
                            width: 140,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(value: r.ratio, minHeight: 5, color: r.tone.fg),
                            ),
                          ),
                        ),
                      if (instructions != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(instructions, style: Ex.mutedSmall),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Confidence(answers.obj(k)?['confidence']),
              ],
            );
          }(),
      ],
    );
  }
}

/// Question stems from the request text (`Question <id> (n marks):\n{json}`).
Map<String, ({String stem, int marks})> _stems(Json result) {
  final out = <String, ({String stem, int marks})>{};
  final text = (result.obj('request')?.list('input') ?? []).map((b) => b.str('text')).join('\n');
  for (final m in RegExp(r'Question ([0-9a-f]{24}) \((\d+) marks?\):\n(.+)').allMatches(text)) {
    var stem = '';
    try {
      final c = jsonDecode(m.group(3)!);
      if (c is Map && c['stem'] is String) stem = c['stem'] as String;
    } catch (_) {
      // not JSON: leave it blank
    }
    out[m.group(1)!] = (stem: stem, marks: int.parse(m.group(2)!));
  }
  return out;
}

class _QuestionTable extends StatelessWidget {
  const _QuestionTable({required this.result, required this.lesson});
  final Json result;
  final String lesson;

  static const _cols = [('correct', 'Answer key correct', false), ('clear', 'Clear', false), ('difficulty', 'Difficulty', true)];

  Widget _cell(Json answers, Json qs, String id, String k, bool invert) {
    final key = '${id}_$k';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _Verdict(_read(answers.obj(key), qs.obj(key), invert: invert), small: true),
        const SizedBox(height: 2),
        Confidence(answers.obj(key)?['confidence']),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final answers = _answers(result), qs = _questions(result);
    final idRe = RegExp(r'^([0-9a-f]{24})_');
    final ids = <String>{
      for (final k in [...qs.keys, ...answers.keys]) ?idRe.firstMatch(k)?.group(1),
    }.toList();
    final info = _stems(result);
    final flagged = ids.where((id) => answers.obj('${id}_correct')?['noul'] == false).length;
    final wide = isWide(context);

    Widget stem(String id) {
      final s = info[id];
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _Link(
            s != null && s.stem.isNotEmpty ? s.stem : 'Question ${id.substring(id.length - 6)}',
            onTap: () => goToLesson(context, lesson, '?tab=questions&q=$id'),
          ),
          if (s != null) Text(' · ${plural(s.marks, 'mark')}', style: Ex.mutedSmall),
        ],
      );
    }

    final head = Ex.text(size: 12.5, weight: FontWeight.w600, color: Ex.muted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            style: Ex.mutedSmall,
            children: [
              TextSpan(text: '${plural(ids.length, 'question')} checked'),
              if (flagged > 0)
                TextSpan(
                  text: ' · ${n(flagged)} with an answer key that may be wrong',
                  style: const TextStyle(color: Ex.redInk),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (wide)
          Table(
            columnWidths: const {0: FixedColumnWidth(32), 1: FlexColumnWidth(2.2), 2: FlexColumnWidth(1), 3: FlexColumnWidth(1), 4: FlexColumnWidth(1)},
            defaultVerticalAlignment: TableCellVerticalAlignment.top,
            children: [
              TableRow(
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: Ex.line3)),
                ),
                children: [
                  for (final h in ['#', 'Question', for (final c in _cols) c.$2])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                      child: Text(h, style: head),
                    ),
                ],
              ),
              for (final (i, id) in ids.indexed)
                TableRow(
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: Ex.line2)),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text('${i + 1}', style: Ex.mutedSmall),
                    ),
                    Padding(padding: const EdgeInsets.all(8), child: stem(id)),
                    for (final c in _cols) Padding(padding: const EdgeInsets.all(8), child: _cell(answers, qs, id, c.$1, c.$3)),
                  ],
                ),
            ],
          )
        else
          for (final (i, id) in ids.indexed)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Ex.line2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 24, child: Text('${i + 1}', style: Ex.mutedSmall)),
                      Expanded(child: stem(id)),
                    ],
                  ),
                  for (final c in _cols)
                    Padding(
                      padding: const EdgeInsets.only(left: 24, top: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(width: 130, child: Text(c.$2, style: Ex.mutedSmall)),
                          Expanded(child: _cell(answers, qs, id, c.$1, c.$3)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
      ],
    );
  }
}

final _point = RegExp(r'^Does the answer earn this marking point:\s*');

/// A marking trial's result: the marks, each marking point and the answer that was marked.
class MarkingResult extends StatelessWidget {
  const MarkingResult({super.key, required this.result, this.showAnswer = true});
  final Json result;
  final bool showAnswer;
  @override
  Widget build(BuildContext context) {
    final answers = _answers(result), qs = _questions(result);
    final marks = answers.obj('marks');
    final mq = qs.obj('marks');
    final crit = mq?['criteria'];
    final max = mq != null && mq['type'] == 'score' && crit is List ? crit.length - 1 : null;
    final pointRe = RegExp(r'^point_\d+$');
    final points = <String>{...qs.keys, ...answers.keys}.where(pointRe.hasMatch).toList()
      ..sort((a, b) => int.parse(a.substring(6)) - int.parse(b.substring(6)));
    final learner = (result.obj('request')?.list('input') ?? []).skip(1).toList();
    final score = marks?['score'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // As the web's .ai-score: a white card with the score and its confidence.
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Ex.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Ex.line),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: score is num ? n(score) : '—',
                      style: Ex.heading(size: 38, weight: FontWeight.w800),
                    ),
                    if (max != null)
                      TextSpan(
                        text: ' / ${n(max)}',
                        style: Ex.heading(size: 22, color: Ex.muted, weight: FontWeight.w700),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(max != null ? (max == 1 ? 'mark' : 'marks') : 'Marks', style: Ex.strong),
                  Confidence(marks?['confidence']),
                ],
              ),
            ],
          ),
        ),
        if (points.isNotEmpty) ...[
          const BlockTitle('Marking points'),
          for (final k in points)
            () {
              final earned = answers.obj(k)?['noul'];
              final tone = earned == true
                  ? Tone.ok
                  : earned == false
                  ? Tone.bad
                  : Tone.off;
              return LineRow(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(color: tone.bg, shape: BoxShape.circle),
                    child: Icon(
                      earned == true
                          ? Icons.check
                          : earned == false
                          ? Icons.close
                          : Icons.info_outline,
                      size: 16,
                      color: tone.fg,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text((qs.obj(k)?.s('instructions') ?? k).replaceFirst(_point, ''), style: Ex.text(size: 14)),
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
                  const SizedBox(width: 8),
                  Confidence(answers.obj(k)?['confidence']),
                ],
              );
            }(),
        ],
        if (showAnswer && learner.isNotEmpty) ...[
          const BlockTitle('The answer marked'),
          for (final b in learner)
            b.str('type') == 'text'
                ? Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Ex.paper2, borderRadius: BorderRadius.circular(10)),
                    child: SelectableText(b.str('text'), style: Ex.text(size: 14, height: 1.45)),
                  )
                : Row(
                    children: [
                      const Icon(Icons.photo_camera_outlined, size: 14, color: Ex.muted),
                      const SizedBox(width: 6),
                      Text('A photo (${b.s('mime_type') ?? 'image'}); photos are not kept.', style: Ex.mutedSmall),
                    ],
                  ),
        ],
      ],
    );
  }
}

/// What a finished run found, by its kind.
class JobResultView extends StatelessWidget {
  const JobResultView({super.key, required this.job});
  final Json job;
  @override
  Widget build(BuildContext context) {
    final r = job.obj('result');
    if (r == null || r['answers'] == null) return Text('No answers were kept for this run.', style: Ex.text(size: 14, color: Ex.muted));
    return switch (job.i('kind')) {
      0 => _LessonScorecard(r),
      1 => _QuestionTable(result: r, lesson: job.str('lesson')),
      2 => MarkingResult(result: r),
      _ => const SizedBox(),
    };
  }
}

// ---------- one run ----------

/// One run: what it found, its cost, and cancel or retry. Polls every 3 s while it is queued or running.
/// onChanged gets the fresh run whenever its status or tokens change; onRetried the new run.
class JobDetailView extends StatefulWidget {
  const JobDetailView({super.key, required this.id, this.inLesson = false, this.onChanged, this.onRetried, this.onLeave});
  final String id;
  final bool inLesson;
  final ValueChanged<Json>? onChanged;
  final ValueChanged<Json>? onRetried;

  /// Called before following a link out of the run (e.g. to close a panel).
  final VoidCallback? onLeave;
  @override
  State<JobDetailView> createState() => _JobDetailViewState();
}

class _JobDetailViewState extends State<JobDetailView> {
  Json? _job;
  Object? _error;
  LessonWhere? _where;
  bool _busy = false;
  bool _fetching = false;
  late final Timer _poll;

  @override
  void initState() {
    super.initState();
    _fetch();
    _poll = every(const Duration(seconds: 3), () {
      final j = _job;
      if (j != null && isActive(j) && !_fetching) _fetch();
    });
  }

  @override
  void dispose() {
    _poll.cancel();
    super.dispose();
  }

  Future<void> _fetch() async {
    _fetching = true;
    try {
      final j = await api.job(widget.id);
      if (!mounted) return;
      final before = _job;
      setState(() => (_job = j, _error = null));
      if (before != null && '${before['status']}:${before['input']}' != '${j['status']}:${j['input']}') widget.onChanged?.call(j);
      if (_where == null) {
        lessonWhere(j.str('lesson')).then((w) {
          if (mounted) setState(() => _where = w);
        }, onError: (_) {});
      }
    } catch (e) {
      if (mounted && _job == null) setState(() => _error = e);
    } finally {
      _fetching = false;
    }
  }

  bool _may(String action) {
    final j = _job!;
    final chain = _where?.chain ?? [(scope: 7, object: j.str('lesson'))];
    return session.can('jobs', action, chain);
  }

  Future<void> _cancel() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await api.cancelJob(widget.id);
      toast('Run cancelled');
    } catch (e) {
      toastError(e);
    } finally {
      await _fetch();
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _retry() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final j = await api.retryJob(widget.id);
      toast(j.i('kind') == 2 ? 'Marked again' : 'Started again');
      widget.onRetried?.call(j);
    } catch (e) {
      toastError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final j = _job;
    if (j == null) {
      return _error != null ? ErrorState(error: _error, retry: _fetch) : const Padding(padding: EdgeInsets.all(22), child: Skeleton(rows: 4, height: 64));
    }
    final active = isActive(j);
    final cancelled = isCancelled(j);
    final result = j.obj('result');
    final enc = const JsonEncoder.withIndent('  ');

    // As the web's small ghost buttons in the drawer head; on phones they sit on the right under the head.
    final wide = isWide(context);
    final Widget? headAction = active && _may('cancel')
        ? _SmallButton(icon: Icons.close, label: 'Cancel', onPressed: _busy ? null : _cancel)
        : !active && _may('retry')
        ? _SmallButton(icon: Icons.refresh, label: j.i('status') == 2 ? 'Run again' : 'Retry', onPressed: _busy ? null : _retry)
        : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 32),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _KindIcon(j, size: 52),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(jobKind[j.i('kind')]?.$1 ?? 'AI run', style: Ex.heading(size: 20)),
                  const SizedBox(height: 3),
                  Text.rich(
                    TextSpan(
                      style: Ex.text(size: 13.5, color: Ex.muted),
                      children: [
                        widget.inLesson
                            ? TextSpan(text: j.str('lesson_name'))
                            : WidgetSpan(
                                alignment: PlaceholderAlignment.baseline,
                                baseline: TextBaseline.alphabetic,
                                child: _Link(
                                  j.str('lesson_name'),
                                  onTap: () {
                                    widget.onLeave?.call();
                                    goToLesson(context, j.str('lesson'));
                                  },
                                ),
                              ),
                        TextSpan(text: ' · ${j.s('staff_name') ?? 'Someone'} · '),
                        WidgetSpan(
                          alignment: PlaceholderAlignment.baseline,
                          baseline: TextBaseline.alphabetic,
                          child: Tooltip(
                            message: dateTime(j.n('created')),
                            child: Text(ago(j.n('created')), style: Ex.text(size: 13.5, color: Ex.muted)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (wide && headAction != null) headAction,
            // Room for the panel's close button.
            const SizedBox(width: 48),
          ],
        ),
        if (!wide && headAction != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Align(alignment: Alignment.centerRight, child: headAction),
          ),
        const SizedBox(height: 14),
        Ticking(
          on: active,
          builder: (c, now) => FactGrid([
            ('Status', Align(alignment: Alignment.centerLeft, child: JobChip(j))),
            ('Input tokens', Text(n(j.i('input')))),
            ('Cost', Text(usd(j.i('cost')))),
            ('Took', Text(duration(took(j, now)))),
          ]),
        ),
        if (active)
          Container(
            margin: const EdgeInsets.only(top: 16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Ex.paper2, borderRadius: BorderRadius.circular(12)),
            child: Row(
              children: [
                const _Spin(size: 18),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('${j.i('status') == 0 ? 'Waiting to start.' : 'Gemini is reading it.'} This page updates by itself.', style: Ex.text(size: 14)),
                ),
              ],
            ),
          ),
        if (j.i('status') == 3)
          cancelled
              ? Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    'Cancelled before it finished. Its answers are not kept, even if Gemini still sends them.',
                    style: Ex.text(size: 14, color: Ex.muted),
                  ),
                )
              : FormError('It failed: ${(j.s('error') ?? 'no reason given').replaceFirst(RegExp(r'\.+$'), '')}.'),
        if (j.i('status') == 2) ...[const SizedBox(height: 18), JobResultView(job: j)],
        if (result != null) ...[
          const SizedBox(height: 14),
          _JsonBlock(
            title: 'Request sent',
            count: '(${plural(result.obj('request')?.obj('questions')?.length ?? 0, 'question')})',
            text: enc.convert(result['request']),
          ),
          _JsonBlock(title: 'Answers and usage', text: enc.convert({'answers': result['answers'], 'usage': result['usage']})),
        ],
        const SizedBox(height: 12),
        Text(
          '${j.str('model')} · prompt ${j.str('prompt')} · started ${dateTime(j.n('created'))}${(j.n('finished') ?? 0) != 0 ? ' · finished ${dateTime(j.n('finished'))}' : ''}',
          style: Ex.mutedSmall,
        ),
        if (!widget.inLesson && session.canAny('jobs', 'view'))
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: _Link(
                'Every run on this lesson',
                onTap: () {
                  widget.onLeave?.call();
                  context.go('/ai?lesson=${j.str('lesson')}');
                },
              ),
            ),
          ),
      ],
    );
  }
}

/// As the web's `details` block: a line above, a triangle before the summary, the JSON below when open.
class _JsonBlock extends StatefulWidget {
  const _JsonBlock({required this.title, this.count, required this.text});
  final String title;
  final String? count;
  final String text;
  @override
  State<_JsonBlock> createState() => _JsonBlockState();
}

class _JsonBlockState extends State<_JsonBlock> {
  bool _open = false;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.only(top: 8),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: Ex.line2)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: widget.title,
                          style: Ex.text(size: 14, weight: FontWeight.w600),
                        ),
                        if (widget.count != null)
                          TextSpan(
                            text: ' ${widget.count}',
                            style: Ex.text(size: 14, weight: FontWeight.w600, color: Ex.muted),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_open)
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxHeight: 420),
            margin: const EdgeInsets.only(top: 6, bottom: 4),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Ex.paper2, borderRadius: BorderRadius.circular(10)),
            child: SingleChildScrollView(
              child: SelectableText(
                widget.text,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12, color: Ex.ink2, height: 1.4),
              ),
            ),
          ),
      ],
    ),
  );
}

/// The web's .btn.sm.ghost: a small bordered pill with an icon and a label.
class _SmallButton extends StatelessWidget {
  const _SmallButton({required this.icon, required this.label, required this.onPressed});
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 8),
    child: OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 32),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        visualDensity: VisualDensity.compact,
        textStyle: Ex.text(size: 13.5, weight: FontWeight.w600),
      ),
    ),
  );
}

/// A run's detail as a side panel (desktop) or full page (phones). A retry switches it to the new run.
Future<void> openJob(BuildContext context, String id, {bool inLesson = false, ValueChanged<Json>? onChanged, ValueChanged<Json>? onRetried}) => openPanel(
  context,
  title: 'AI run',
  wide: true,
  builder: (c) => _JobPanel(id: id, inLesson: inLesson, onChanged: onChanged, onRetried: onRetried),
);

class _JobPanel extends StatefulWidget {
  const _JobPanel({required this.id, required this.inLesson, this.onChanged, this.onRetried});
  final String id;
  final bool inLesson;
  final ValueChanged<Json>? onChanged;
  final ValueChanged<Json>? onRetried;
  @override
  State<_JobPanel> createState() => _JobPanelState();
}

class _JobPanelState extends State<_JobPanel> {
  late String _id = widget.id;
  @override
  Widget build(BuildContext context) => JobDetailView(
    key: ValueKey(_id),
    id: _id,
    inLesson: widget.inLesson,
    onChanged: widget.onChanged,
    onLeave: () => Navigator.of(context).pop(),
    onRetried: (j) {
      widget.onRetried?.call(j);
      setState(() => _id = j.str('id'));
    },
  );
}

// ---------- the lesson's "AI checks" tab ----------

/// Polls runs still queued or running in a list (at most 10), and replaces them as they change.
/// Returns true when one of them finished.
Future<bool> refreshLiveRuns(List<Json> items, void Function(Map<String, Json> fresh) replace) async {
  final live = items.where(isActive).take(10).toList();
  if (live.isEmpty) return false;
  final fresh = await Future.wait(live.map((j) => api.job(j.str('id')).then<Json?>((x) => x, onError: (_) => null)));
  final byId = {for (final x in fresh.whereType<Json>()) x.str('id'): x};
  replace(byId);
  return live.any((j) => byId[j.str('id')] != null && !isActive(byId[j.str('id')]!));
}

/// The lesson page's "AI checks" tab: start a lesson or question check, and the lesson's recent runs.
/// Show the tab when `session.canAny('jobs', 'view') || session.can('jobs', 'start AI run', chain)`.
class LessonAi extends StatefulWidget {
  const LessonAi({super.key, required this.lesson, required this.chain});
  final String lesson;

  /// The lesson and its ancestors in the curriculum, for scoped permission checks.
  final List<Place> chain;
  @override
  State<LessonAi> createState() => _LessonAiState();
}

class _LessonAiState extends State<LessonAi> {
  // As the web's .btn.sm.
  static final _sm = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(0, 32)),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 14)),
    textStyle: WidgetStatePropertyAll(Ex.text(size: 13.5, weight: FontWeight.w600)),
  );
  List<Json> _items = [];
  String? _next;
  late bool _loading = _mayList;
  Object? _error;
  int? _starting;
  bool _polling = false;
  late final Timer _poll;

  bool get _mayStart => session.can('jobs', 'start AI run', widget.chain);
  bool get _mayList => session.canAny('jobs', 'view');

  @override
  void initState() {
    super.initState();
    _load();
    _poll = every(const Duration(seconds: 3), _refreshLive);
  }

  @override
  void didUpdateWidget(covariant LessonAi old) {
    super.didUpdateWidget(old);
    if (old.lesson != widget.lesson) _load();
  }

  @override
  void dispose() {
    _poll.cancel();
    super.dispose();
  }

  Future<void> _refreshLive() async {
    if (_polling) return;
    _polling = true;
    try {
      await refreshLiveRuns(_items, (fresh) {
        if (mounted) setState(() => _items = [for (final j in _items) fresh[j.str('id')] ?? j]);
      });
    } finally {
      _polling = false;
    }
  }

  Future<void> _load({bool quiet = false}) async {
    if (!_mayList) return;
    if (!quiet) setState(() => _loading = true);
    try {
      final r = await api.jobs(lesson: widget.lesson, limit: 10);
      if (mounted) setState(() => (_items = r.list('items'), _next = r.s('next'), _error = null));
    } catch (e) {
      if (mounted && !quiet) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _start(int kind) async {
    if (_starting != null) return;
    setState(() => _starting = kind);
    try {
      final j = await api.startJob(widget.lesson, kind);
      if (mounted) setState(() => _items = [j, ..._items.where((x) => x['id'] != j['id'])]);
      toast(kind == 0 ? 'Lesson check started' : 'Question check started');
    } catch (e) {
      toastError(e);
    } finally {
      if (mounted) setState(() => _starting = null);
    }
  }

  void _replace(Json j) => setState(() => _items = [for (final x in _items) x['id'] == j['id'] ? j : x]);

  void _open(String id) => openJob(
    context,
    id,
    inLesson: true,
    onChanged: (j) => mounted ? _replace(j) : null,
    onRetried: (j) {
      if (mounted) setState(() => _items = [j, ..._items]);
    },
  );

  @override
  Widget build(BuildContext context) {
    final start = _mayStart;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // As the web's .state-bar.ai-start: a white card, the words across, the buttons on the right.
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Ex.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Ex.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Check with AI', style: Ex.strong),
              const SizedBox(height: 2),
              Text(
                'Gemini answers yes, no or a level for each check, with how sure it is. It reads the latest saved version. Each run costs a fraction of a cent.',
                style: Ex.mutedSmall,
              ),
              const SizedBox(height: 10),
              if (!start)
                Text('You can read runs here but not start them.', style: Ex.mutedSmall)
              else
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      style: _sm,
                      onPressed: _starting != null ? null : () => _start(0),
                      icon: _starting == 0 ? const _Spin(size: 16, color: Colors.white) : const Icon(Icons.auto_awesome_outlined, size: 16),
                      label: Text(_starting == 0 ? 'Starting…' : 'Check the lesson'),
                    ),
                    OutlinedButton.icon(
                      style: _sm,
                      onPressed: _starting != null ? null : () => _start(1),
                      icon: _starting == 1 ? const _Spin(size: 16) : const Icon(Icons.layers_outlined, size: 16),
                      label: Text(_starting == 1 ? 'Starting…' : 'Check the questions'),
                    ),
                  ],
                ),
            ],
          ),
        ),
        SectionTitle(
          'Recent runs',
          trailing: _mayList && _items.isNotEmpty
              ? InkWell(
                  onTap: () => context.go('/ai?lesson=${widget.lesson}'),
                  child: Text(
                    'All runs on this lesson',
                    style: Ex.text(size: 13, color: Ex.tealInk, weight: FontWeight.w500).copyWith(decoration: TextDecoration.underline, decorationColor: Ex.tealInk),
                  ),
                )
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
            body: start
                ? 'Check the lesson or its questions with the buttons above. Try marking a sample answer from a question.'
                : 'Nobody has checked this lesson with AI yet.',
          )
        else ...[
          const Divider(),
          for (final j in _items) JobRow(job: j, showLesson: false, onTap: () => _open(j.str('id'))),
          if (_next != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Center(
                child: OutlinedButton(onPressed: () => context.go('/ai?lesson=${widget.lesson}'), child: const Text('See every run')),
              ),
            ),
        ],
      ],
    );
  }
}

// ---------- "Try marking" on a question ----------

/// Marks a sample answer for a question (Json with at least id and marks): typed, or a photo.
Future<void> openTryMarking(BuildContext context, Json question) => openModal<void>(context, (c) => TryMarking(question: question));

String _mimeOf(String? ext) => switch ((ext ?? '').toLowerCase()) {
  'png' => 'image/png',
  'webp' => 'image/webp',
  'gif' => 'image/gif',
  'heic' => 'image/heic',
  'heif' => 'image/heif',
  _ => 'image/jpeg',
};

class TryMarking extends StatefulWidget {
  const TryMarking({super.key, required this.question});
  final Json question;
  @override
  State<TryMarking> createState() => _TryMarkingState();
}

class _TryMarkingState extends State<TryMarking> {
  String _mode = 'text';
  final _answer = TextEditingController();
  PlatformFile? _file;
  bool _busy = false;
  String? _error;
  Json? _result;

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  bool get _ready => _mode == 'text' ? _answer.text.trim().isNotEmpty : _file?.bytes != null;

  Future<void> _pick() async {
    try {
      final r = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
      final f = r?.files.firstOrNull;
      if (f != null && mounted) setState(() => _file = f);
    } catch (e) {
      toastError(e);
    }
  }

  Future<void> _submit() async {
    if (!_ready || _busy) return;
    setState(() => (_busy = true, _error = null));
    try {
      // The photo goes as it is (the web scales big photos down first; the API takes either).
      final body = _mode == 'text' ? {'answer': _answer.text.trim()} : {'image': base64Encode(_file!.bytes!), 'mime': _mimeOf(_file!.extension)};
      final j = await api.mark(widget.question.str('id'), body);
      if (!mounted) return;
      if (j.i('status') == 3) {
        setState(() => _error = 'Marking failed: ${(j.s('error') ?? 'no reason given').replaceFirst(RegExp(r'\.+$'), '')}. Try again in a moment.');
      } else {
        setState(() => _result = j);
      }
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _result;
    final marks = widget.question.i('marks');
    if (r != null) {
      return ModalFrame(
        title: 'Try marking',
        intro:
            'Marked against this question\'s marking scheme (${plural(marks, 'mark')}), the way school scans will be. '
            '${n(r.i('input'))} input tokens, ${usd(r.i('cost'))}.',
        actions: [
          OutlinedButton(onPressed: () => setState(() => _result = null), child: const Text('Try another answer')),
          FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Done')),
        ],
        children: [if (r.obj('result') != null) MarkingResult(result: r.obj('result')!, showAnswer: _mode == 'text')],
      );
    }
    final f = _file;
    return ModalFrame(
      title: 'Try marking',
      intro:
          'Mark a sample answer with Gemini, using the latest version of this question and its marking scheme. Type an answer, or upload a photo of a handwritten one.',
      busy: _busy,
      error: _error,
      actions: [
        OutlinedButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton.icon(
          onPressed: _busy || !_ready ? null : _submit,
          icon: _busy ? const _Spin(size: 16, color: Colors.white) : const Icon(Icons.auto_awesome_outlined, size: 18),
          label: Text(_busy ? 'Marking…' : 'Mark it'),
        ),
      ],
      children: [
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'text', icon: Icon(Icons.edit_outlined, size: 16), label: Text('Type it')),
            ButtonSegment(value: 'photo', icon: Icon(Icons.photo_camera_outlined, size: 16), label: Text('Photo')),
          ],
          selected: {_mode},
          onSelectionChanged: _busy ? null : (s) => setState(() => _mode = s.first),
        ),
        const SizedBox(height: 14),
        if (_mode == 'text')
          TextField(
            controller: _answer,
            minLines: 6,
            maxLines: 12,
            maxLength: 20000,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(labelText: 'Learner\'s answer', hintText: 'Write the answer as a learner would…', alignLabelWithHint: true),
          )
        else ...[
          Text(
            'Photo of the written answer',
            style: Ex.text(size: 13, weight: FontWeight.w600, color: Ex.muted),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _busy ? null : _pick,
              icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
              label: Text(f == null ? 'Choose a photo' : 'Choose another photo'),
            ),
          ),
          const Hint('JPEG, PNG or a phone photo. The photo is not kept.'),
          if (f?.bytes != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: Image.memory(f!.bytes!, fit: BoxFit.contain, semanticLabel: 'The answer to mark'),
                ),
              ),
            ),
        ],
      ],
    );
  }
}
