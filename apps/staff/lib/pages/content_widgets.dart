// Shared pieces for lesson and question content (mirrors dashboard/src/pages/content.tsx, view half):
// rendering the version JSON, side by side compare, approvals, verdicts, the review box, version lists,
// plus small helpers (a dialog-or-sheet opener, query-string updates) used by Curriculum and Reviews.

import 'dart:convert';

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../session.dart';
import 'content_doc.dart';

// ---------- helpers ----------

/// Changes the query string of the current address (null removes a key), keeping the path.
void setQuery(BuildContext context, Map<String, String?> changes) {
  final uri = GoRouterState.of(context).uri;
  final q = {...uri.queryParameters};
  changes.forEach((k, v) => v == null ? q.remove(k) : q[k] = v);
  context.go(Uri(path: uri.path, queryParameters: q.isEmpty ? null : q).toString());
}

/// A custom form: a centred dialog on desktop, a full-height bottom sheet on phones.
Future<T?> openSheet<T>(BuildContext context, {required WidgetBuilder builder, bool dismissible = false}) {
  if (isWide(context)) {
    return showDialog<T>(
      context: context,
      barrierDismissible: dismissible,
      builder: (c) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: builder(c)),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: dismissible,
    enableDrag: false,
    builder: (c) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
      child: builder(c),
    ),
  );
}

/// The title row of a custom form, with a close button.
class SheetHead extends StatelessWidget {
  const SheetHead(this.title, {super.key, this.onClose});
  final String title;
  final VoidCallback? onClose;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(title, style: Ex.heading(size: 19))),
      IconButton(tooltip: 'Close', onPressed: onClose, icon: const Icon(Icons.close)),
    ],
  );
}

/// A red notice inside a form.
class FormError extends StatelessWidget {
  const FormError(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: Ex.redSoft, borderRadius: BorderRadius.circular(10)),
    child: Row(
      children: [
        const Icon(Icons.error_outline, size: 18, color: Ex.redInk),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: Ex.text(size: 13.5, color: Ex.redInk)),
        ),
      ],
    ),
  );
}

/// A round icon in a tone, as at the start of a row.
class ToneIcon extends StatelessWidget {
  const ToneIcon(this.icon, {super.key, this.tone = Tone.info, this.size = 34});
  final IconData icon;
  final Tone tone;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    // The web's .row-icon: a rounded square (10 px corners at 36, 9 at 30).
    decoration: BoxDecoration(color: tone.bg, borderRadius: BorderRadius.circular(size >= 34 ? 10 : 9)),
    child: Icon(icon, size: size * 0.46, color: tone.fg),
  );
}

Tone verdictTone(int v) => v == 0
    ? Tone.ok
    : v == 1
    ? Tone.wait
    : Tone.bad;
IconData verdictIcon(int v) => v == 0
    ? Icons.check
    : v == 1
    ? Icons.undo
    : Icons.close;

/// "Latest draft / Live / Side by side".
enum Mode { draft, live, compare }

class ModeSwitch extends StatelessWidget {
  const ModeSwitch({super.key, required this.value, required this.onChanged});
  final Mode value;
  final ValueChanged<Mode> onChanged;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: FilterTabs<Mode>(
      value: value,
      options: const [(Mode.draft, 'Latest draft', null), (Mode.live, 'Live', null), (Mode.compare, 'Side by side', null)],
      onChanged: onChanged,
    ),
  );
}

/// Five bars, the first `value` filled.
class Difficulty extends StatelessWidget {
  const Difficulty(this.value, {super.key});
  final int value;
  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Difficulty $value of 5',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Container(
            width: 4,
            height: 4.0 + i * 2,
            margin: const EdgeInsets.only(right: 2),
            decoration: BoxDecoration(color: i <= value ? Ex.ink2 : Ex.line3, borderRadius: BorderRadius.circular(2)),
          ),
      ],
    ),
  );
}

// ---------- rendering plain text with light structure ----------

sealed class _Block {}

class _Para extends _Block {
  _Para(this.text, {this.head = false});
  final String text;
  final bool head;
}

class _List extends _Block {
  _List(this.ordered, this.items);
  final bool ordered;
  final List<String> items;
}

final _bullet = RegExp(r'^\s*[-*•]\s+'), _number = RegExp(r'^\s*\d+[.)]\s+'), _head = RegExp(r'^#{1,4}\s+');

/// Splits plain text into paragraphs, "- " and "1. " lists and "# " headings.
List<_Block> _blocks(String text) {
  final out = <_Block>[];
  var para = <String>[];
  void flush() {
    if (para.isNotEmpty) out.add(_Para(para.join('\n')));
    para = [];
  }

  for (final line in text.split('\n')) {
    final last = out.isEmpty ? null : out.last;
    if (line.trim().isEmpty) {
      flush();
    } else if (_bullet.hasMatch(line) || _number.hasMatch(line)) {
      flush();
      final ordered = !_bullet.hasMatch(line);
      final item = line.replaceFirst(ordered ? _number : _bullet, '');
      if (last is _List && last.ordered == ordered) {
        last.items.add(item);
      } else {
        out.add(_List(ordered, [item]));
      }
    } else if (_head.hasMatch(line)) {
      flush();
      out.add(_Para(line.replaceFirst(_head, ''), head: true));
    } else {
      para.add(line);
    }
  }
  flush();
  return out;
}

class Prose extends StatelessWidget {
  const Prose(this.text, {super.key, this.style});
  final String text;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) {
    final body = style ?? Ex.text(size: 15, height: 1.55);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final b in _blocks(text))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: switch (b) {
              _Para(head: true) => Text(b.text, style: Ex.heading(size: 15)),
              _Para() => SelectableText(b.text, style: body),
              _List() => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, item) in b.items.indexed)
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 3),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 24,
                            child: Text(b.ordered ? '${i + 1}.' : '•', style: body.copyWith(color: Ex.muted)),
                          ),
                          Expanded(child: SelectableText(item, style: body)),
                        ],
                      ),
                    ),
                ],
              ),
            },
          ),
      ],
    );
  }
}

/// A block of content, marked when it differs from the other side of a compare.
class _Block2 extends StatelessWidget {
  const _Block2({required this.child, this.changed = false});
  final Widget child;
  final bool changed;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 12),
    // The web's .changed: a teal bar on the left over a soft teal wash that fades out.
    padding: changed ? const EdgeInsets.only(left: 10) : EdgeInsets.zero,
    transform: changed ? Matrix4.translationValues(-10, 0, 0) : null,
    decoration: changed
        ? const BoxDecoration(
            gradient: LinearGradient(colors: [Ex.tealSoft, Color(0x00E3F7F2)], stops: [0, 0.7]),
            border: Border(left: BorderSide(color: Ex.teal, width: 3)),
          )
        : null,
    child: child,
  );
}

Widget _h3(String t) => Padding(
  padding: const EdgeInsets.only(bottom: 6),
  child: Text(t, style: Ex.heading(size: 16)),
);

/// The web's .state-bar: a white card with the status on the left and the actions on the right
/// (under the status, still on the right, on phones).
class StateBar extends StatelessWidget {
  const StateBar({super.key, required this.status, this.actions = const []});
  final Widget status;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final acts = Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.end, crossAxisAlignment: WrapCrossAlignment.center, children: actions);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Ex.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Ex.line),
      ),
      child: wide || actions.isEmpty
          ? Row(
              children: [
                Expanded(child: status),
                if (actions.isNotEmpty) ...[const SizedBox(width: 14), acts],
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                status,
                const SizedBox(height: 10),
                Align(alignment: Alignment.centerRight, child: acts),
              ],
            ),
    );
  }
}

/// The web's .cv: the shown version in a white card.
class DocCard extends StatelessWidget {
  const DocCard({super.key, required this.child, this.dense = false});
  final Widget child;

  /// 16 all round, as .cv-compare .cv.
  final bool dense;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    // 20/22 on wide screens, 16 on phones (the web's media rule).
    padding: isWide(context) && !dense ? const EdgeInsets.symmetric(horizontal: 22, vertical: 20) : const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Ex.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Ex.line),
    ),
    child: child,
  );
}

/// Keys this editor does not show, kept as they are.
/// As the web's details.details: a line above, a turning triangle before the summary, the body when open.
class Details extends StatefulWidget {
  const Details({super.key, required this.summary, required this.child});
  final Widget summary;
  final Widget child;
  @override
  State<Details> createState() => _DetailsState();
}

class _DetailsState extends State<Details> {
  bool _open = false;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.only(top: 8),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: Ex.line2)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                AnimatedRotation(
                  turns: _open ? 0.25 : 0,
                  duration: const Duration(milliseconds: 150),
                  child: const CustomPaint(size: Size(9, 10), painter: _Triangle()),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: DefaultTextStyle.merge(
                    style: Ex.text(size: 14, weight: FontWeight.w600),
                    child: widget.summary,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_open) widget.child,
      ],
    ),
  );
}

class _Triangle extends CustomPainter {
  const _Triangle({this.color = Ex.ink});
  final Color color;
  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, size.height / 2)
      ..lineTo(0, size.height)
      ..close(),
    Paint()..color = color,
  );
  @override
  bool shouldRepaint(_Triangle old) => old.color != color;
}

class _Extra extends StatefulWidget {
  const _Extra(this.extra);
  final Map<String, dynamic> extra;
  @override
  State<_Extra> createState() => _ExtraState();
}

/// As the web's details element: a small turning mark before the summary; the JSON shows when open.
class _ExtraState extends State<_Extra> {
  bool _open = false;
  @override
  Widget build(BuildContext context) {
    final extra = widget.extra;
    if (extra.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedRotation(
                  turns: _open ? 0.25 : 0,
                  duration: const Duration(milliseconds: 150),
                  child: const CustomPaint(
                    size: Size(8, 9),
                    painter: _Triangle(color: Ex.muted),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text('Also in this version: ${extra.keys.join(', ')}', style: Ex.text(size: 13.5, color: Ex.muted)),
                ),
              ],
            ),
          ),
        ),
        if (_open) ...[
          const SizedBox(height: 6),
          Text('Fields this editor does not show. They are kept as they are when a new version is saved.', style: Ex.mutedSmall),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Ex.paper3, borderRadius: BorderRadius.circular(8)),
            child: SelectableText(
              const JsonEncoder.withIndent('  ').convert(extra),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12, color: Ex.ink),
            ),
          ),
        ],
      ],
    );
  }
}

class LessonView extends StatelessWidget {
  const LessonView({super.key, required this.doc, this.other});
  final LessonDoc doc;
  final LessonDoc? other;
  @override
  Widget build(BuildContext context) {
    final o = other;
    bool changed(int i) {
      if (o == null) return false;
      final x = i < o.sections.length ? o.sections[i] : null, s = doc.sections[i];
      return x == null || x.heading != s.heading || x.body != s.body;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Block2(
          changed: o != null && o.title != doc.title,
          child: Text(doc.title.isEmpty ? 'Untitled lesson' : doc.title, style: Ex.heading(size: 22, weight: FontWeight.w800)),
        ),
        if (doc.objectives.isNotEmpty)
          _Block2(
            changed: o != null && o.objectives.join('\n') != doc.objectives.join('\n'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [_h3('Learning objectives'), Prose(doc.objectives.map((x) => '- $x').join('\n'))],
            ),
          ),
        if (doc.sections.isEmpty) Text('No sections in this version.', style: Ex.text(color: Ex.muted)),
        for (final (i, s) in doc.sections.indexed)
          _Block2(
            changed: changed(i),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [if (s.heading.isNotEmpty) _h3(s.heading), Prose(s.body)]),
          ),
        if (o != null && o.sections.length > doc.sections.length)
          Text('${n(o.sections.length - doc.sections.length)} more section(s) on the other side.', style: Ex.mutedSmall),
        _Extra(doc.extra),
      ],
    );
  }
}

class QuestionView extends StatelessWidget {
  const QuestionView({super.key, required this.doc, required this.kind, this.marks, this.other});
  final QuestionDoc doc;
  final int kind;
  final int? marks;
  final QuestionDoc? other;
  @override
  Widget build(BuildContext context) {
    final o = other;
    bool diff(Object? a, Object? b) => o != null && !sameJson(a, b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Block2(
          changed: diff(doc.stem, o?.stem),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // As the web's .cv-stem.
              Prose(doc.stem.isEmpty ? '(no question text)' : doc.stem, style: Ex.text(size: 16, weight: FontWeight.w500, height: 1.55)),
              if (marks != null && marks! > 0) ...[const SizedBox(height: 8), Text(marksText(marks!), style: Ex.mutedSmall)],
            ],
          ),
        ),
        if (kind == 0 || doc.options.isNotEmpty) ...[
          _Block2(
            changed: diff([doc.options, doc.correct], [o?.options, o?.correct]),
            child: Column(
              children: [
                for (final (i, opt) in doc.options.indexed)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                    decoration: BoxDecoration(
                      color: doc.correct == i ? Ex.tealSoft.withValues(alpha: 0.6) : null,
                      border: const Border(bottom: BorderSide(color: Ex.line2)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: doc.correct == i ? Ex.tealInk : Ex.paper3, shape: BoxShape.circle),
                          child: Text(
                            letter(i),
                            style: Ex.text(size: 12.5, weight: FontWeight.w700, color: doc.correct == i ? Colors.white : Ex.ink),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: SelectableText(opt, style: Ex.text())),
                        if (doc.correct == i) const ToneChip('Correct', tone: Tone.ok, icon: Icons.check),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (kind == 0 && doc.correct == null) const FormError('No correct option is marked.'),
        ],
        if (doc.answer.isNotEmpty)
          _Block2(
            changed: diff(doc.answer, o?.answer),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_h3('Answer'), Prose(doc.answer)]),
          ),
        _Block2(
          changed: diff(doc.scheme, o?.scheme),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _h3('Marking scheme'),
              if (doc.scheme.isEmpty) Text('None written.', style: Ex.text(color: Ex.muted)) else Prose(doc.scheme),
            ],
          ),
        ),
        _Extra(doc.extra),
      ],
    );
  }
}

/// Either kind of content, optionally against another version (changed parts are marked).
class ContentView extends StatelessWidget {
  const ContentView({super.key, required this.kind, required this.content, this.other, this.title, this.qkind, this.marks, this.dense = false});
  final bool dense;
  final String kind;
  final Json? content;
  final Json? other;
  final String? title;
  final int? qkind;
  final int? marks;
  @override
  Widget build(BuildContext context) => DocCard(
    dense: dense,
    child: kind == 'lessons'
        ? LessonView(doc: readLesson(content, title ?? ''), other: other == null ? null : readLesson(other, title ?? ''))
        : QuestionView(doc: readQuestion(content), other: other == null ? null : readQuestion(other), kind: qkind ?? 0, marks: marks),
  );
}

/// Two versions next to each other (stacked on narrow screens); parts that differ are marked.
class SideBySide extends StatelessWidget {
  const SideBySide({super.key, required this.kind, required this.left, required this.right, this.title, this.qkind});
  final String kind;
  final (String, Json?) left;
  final (String, Json?) right;
  final String? title;
  final int? qkind;
  @override
  Widget build(BuildContext context) {
    // The web's .cv-compare: two columns under small uppercase labels, each in its card; stacked on phones.
    Widget col((String, Json?) a, (String, Json?) b) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          a.$1.toUpperCase(),
          style: Ex.text(size: 12.5, weight: FontWeight.w700, color: Ex.muted).copyWith(letterSpacing: 0.75),
        ),
        const SizedBox(height: 6),
        ContentView(kind: kind, content: a.$2, other: b.$2, title: title, qkind: qkind, dense: true),
      ],
    );
    if (!isWide(context)) return Column(children: [col(left, right), const SizedBox(height: 14), col(right, left)]);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: col(left, right)),
        const SizedBox(width: 14),
        Expanded(child: col(right, left)),
      ],
    );
  }
}

// ---------- approvals and verdicts ----------

class Approvals extends StatelessWidget {
  const Approvals({super.key, required this.count, this.needed, this.compact = false});
  final int count;
  final int? needed;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final need = needed ?? approvalsNeeded;
    return Tooltip(
      message: '$count of $need approvals',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < need; i++)
            Container(
              width: 18,
              height: 6,
              margin: const EdgeInsets.only(right: 3),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), color: i < count ? Ex.teal : Ex.line3),
            ),
          if (!compact) ...[const SizedBox(width: 5), Text('$count of $need approvals', style: Ex.text(size: 13, color: Ex.ink))],
        ],
      ),
    );
  }
}

class VerdictList extends StatelessWidget {
  const VerdictList({super.key, required this.reviews, this.empty});
  final List<Json> reviews;
  final String? empty;
  @override
  Widget build(BuildContext context) {
    if (reviews.isEmpty) return empty == null ? const SizedBox.shrink() : Text(empty!, style: Ex.mutedSmall);
    final me = myId();
    return Column(
      children: [
        for (final r in reviews)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Ex.line2)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ToneIcon(verdictIcon(r.i('verdict')), tone: verdictTone(r.i('verdict')), size: 30),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: r.s('staff') == me ? 'You' : r.str('staff_name'),
                              style: Ex.text(size: 14, weight: FontWeight.w600),
                            ),
                            TextSpan(text: '  ${label(verdictLabel, r.i('verdict')).$1.toLowerCase()} · ${ago(r.n('created'))}', style: Ex.mutedSmall),
                          ],
                        ),
                      ),
                      if (r.str('comment').isNotEmpty) ...[const SizedBox(height: 3), SelectableText(r.str('comment'), style: Ex.text(size: 14, height: 1.45))],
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

/// Where an item stands, in one line: live, draft, in review with approvals, or sent back.
class StatusLine extends StatelessWidget {
  const StatusLine({super.key, required this.status, required this.item});
  final int status;
  final ItemData item;
  @override
  Widget build(BuildContext context) {
    final reviews = item.verdicts;
    final approvals = reviews.where((r) => r.i('verdict') == 0).length;
    final sentBack = reviews.where((r) => r.i('verdict') != 0).firstOrNull;
    final latest = item.latest, live = item.live;
    final submitted = item.submitted;
    final note = status == 0
        ? sentBack != null
              ? '${sentBack.str('staff_name')} ${sentBack.i('verdict') == 1 ? 'asked for changes' : 'rejected it'}. Save a new version, then submit it again.'
              : latest != null && latest.s('version') != live
              ? 'Draft saved, not submitted for review yet.'
              : latest != null
              ? 'Nothing new since the live version.'
              : 'Nothing written yet.'
        : status == 2 && live != null
        ? 'Live since ${date(versionTime(live))}'
        : null;
    return Wrap(
      spacing: 10,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        StatusChip(label(contentStatus, status)),
        if (status == 1) Approvals(count: approvals),
        if (status == 1 && submitted != null) Text('submitted ${ago(submitted)}', style: Ex.mutedSmall),
        if (note != null) Text(note, style: Ex.mutedSmall),
        if (live != null && status != 2) const ToneChip('Live version kept', tone: Tone.ok),
      ],
    );
  }
}

// ---------- the review box ----------

/// Approve (main) / request changes / reject, with a comment required for the last two.
class ReviewBox extends StatefulWidget {
  const ReviewBox({super.key, required this.kind, required this.object, required this.version, required this.chain, required this.onDone, this.bare = false});
  final String kind;
  final String object;
  final String version;
  final List<Place> chain;
  final ValueChanged<int> onDone;

  /// Without its card, as in the review pane's decision bar.
  final bool bare;
  @override
  State<ReviewBox> createState() => _ReviewBoxState();
}

class _ReviewBoxState extends State<ReviewBox> {
  final _comment = TextEditingController();
  final _focus = FocusNode();
  String _error = '';
  bool _busy = false;

  @override
  void dispose() {
    _comment.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool _allowed(String a) => session.can('reviews', a, widget.chain);

  Future<void> _decide(int verdict) async {
    final text = _comment.text.trim();
    if (verdict != 0 && text.isEmpty) {
      setState(() => _error = verdict == 1 ? 'Say what needs to change before sending it back.' : 'Say why it is rejected.');
      _focus.requestFocus();
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final r = await api.review(
        resource: resourceOf(widget.kind),
        object: widget.object,
        version: widget.version,
        verdict: verdict,
        comment: text.isEmpty ? null : text,
      );
      forget();
      toast(
        verdict == 0
            ? (r.i('status') == 2 ? 'Approved. That was the last approval needed: it is live now.' : 'Approved')
            : verdict == 1
            ? 'Sent back with your comments'
            : 'Rejected and sent back',
      );
      _comment.clear();
      if (mounted) setState(() => _busy = false);
      widget.onDone(r.i('status'));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e is ApiError && e.code == 'not_in_review'
            ? 'This version is no longer in review: the author saved a newer one, or it was decided already.'
            : errorText(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final approve = ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 120),
      child: FilledButton.icon(onPressed: _busy ? null : () => _decide(0), icon: const Icon(Icons.check, size: 16), label: const Text('Approve')),
    );
    // The web's .review-bar: the hint on the left (wide only), round Request changes and Reject, then Approve.
    final bar = Row(
      children: [
        if (wide)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text('$approvalsNeeded approvals publish it. Sending back or rejecting returns it to the author as a draft.', style: Ex.mutedSmall),
            ),
          )
        else if (!_allowed('approve'))
          const Spacer(),
        if (_allowed('request changes')) ...[
          Tip(icon: Icons.undo, label: 'Request changes', onPressed: _busy ? null : () => _decide(1)),
          const SizedBox(width: 8),
        ],
        if (_allowed('reject')) ...[
          Tip(icon: Icons.close, label: 'Reject', danger: true, onPressed: _busy ? null : () => _decide(2)),
          const SizedBox(width: 8),
        ],
        if (_allowed('approve')) wide ? Padding(padding: const EdgeInsets.only(left: 4), child: approve) : Expanded(child: approve),
      ],
    );
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _comment,
          focusNode: _focus,
          enabled: !_busy,
          minLines: 2,
          maxLines: 6,
          maxLength: 2000,
          onChanged: (_) => _error.isEmpty ? null : setState(() => _error = ''),
          decoration: const InputDecoration(hintText: 'Comment for the author (needed to send back or reject)', counterText: ''),
        ),
        if (_error.isNotEmpty) FormError(_error),
        const SizedBox(height: 8),
        bar,
      ],
    );
    if (widget.bare) return body;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Ex.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Ex.line3),
      ),
      child: body,
    );
  }
}

// ---------- version list ----------

/// Each row shows its verdicts without opening it. needed: approvals that publish a version.
class VersionList extends StatelessWidget {
  const VersionList({super.key, required this.items, this.needed, this.selected, required this.onOpen, this.empty});
  final List<Json> items;
  final int? needed;
  final String? selected;
  final ValueChanged<Json> onOpen;
  final Widget? empty;
  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return empty ?? const SizedBox.shrink();
    // As the web's .list: a line above the first row.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Group(children: [for (final (i, v) in items.indexed) _versionRow(context, v, i)]),
      ],
    );
  }

  Widget _versionRow(BuildContext context, Json v, int i) {
    final ai = v.s('source') == 'ai';
    final size = v.i('size');
    final reviewed = v.b('in_review') || v.i('approvals') > 0 || v.i('changes') > 0 || v.i('rejections') > 0;
    return LineTile(
      selected: selected == v.s('version'),
      onTap: () => onOpen(v),
      leading: ToneIcon(ai ? Icons.auto_awesome_outlined : Icons.history, size: 36),
      title: Wrap(
        spacing: 6,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(i == 0 ? 'Latest' : 'Version ${n(items.length - i)}'),
          if (v.b('current')) const ToneChip('Live', tone: Tone.ok),
          if (v.b('in_review')) const ToneChip('In review', tone: Tone.wait),
          if (ai) const ToneChip('AI', tone: Tone.info),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${v.s('author_name') ?? (ai ? 'AI run' : 'Unknown author')} · ${ago(v.n('created'))} · ${size < 1024 ? '${n(size)} B' : '${(size / 1024).toStringAsFixed(1)} KB'}',
          ),
          if (reviewed)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Approvals(count: v.i('approvals'), needed: needed),
                  if (v.i('changes') > 0) Text('${n(v.i('changes'))} sent back', style: Ex.text(size: 13, color: Ex.ink)),
                  if (v.i('rejections') > 0) Text('${n(v.i('rejections'))} rejected', style: Ex.text(size: 13, color: Ex.ink)),
                ],
              ),
            ),
        ],
      ),
      trailing: isWide(context) ? const Icon(Icons.chevron_right, color: Ex.faint) : null,
    );
  }
}
