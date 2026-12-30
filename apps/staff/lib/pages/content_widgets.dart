// Shared pieces for lesson and question content (mirrors dashboard/src/pages/content.tsx, view half):
// rendering the version JSON, side by side compare, approvals, verdicts, the review box, version lists,
// plus small helpers (a dialog-or-sheet opener, query-string updates) used by Curriculum and Reviews.

import 'dart:typed_data';

import 'package:eduxal_core/content.dart' as cx;
import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../session.dart';
import 'content_doc.dart';
import 'content_media.dart';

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

/// "Amina, Juma (AI)" from hold holders { name, source }.
String holderNames(List<Json> hs) => hs.map((h) => '${h.s('name') ?? 'Someone'}${h.s('source') == 'ai' ? ' (AI)' : ''}').join(', ');

/// Before writing a new version of a sent-back item: take the fix hold (Geek, Dec 26), so two people never
/// fix the same thing. False (with a toast naming who) while someone else, or their AI, is fixing it.
Future<bool> startFix(String kind, String id) async {
  try {
    await api.hold(kind, id, 1);
    return true;
  } on ApiError catch (e) {
    if (e.code == 'held') {
      final h = e.data['holder'];
      toast(h is Map ? '${holderNames([h.cast<String, dynamic>()])} is fixing this' : e.message, bad: true);
      return false;
    }
    toast(errorText(e), bad: true);
    return false;
  }
}

/// Lets go of your own fix hold when you leave the editor without saving.
void endFix(String kind, String id) => api.release(kind, id, 1).ignore();

/// Under a version reviewers sent back: it can't be submitted again; a new version can. Says who is fixing it,
/// and lets those who may release holds free someone else's.
class SentBackNote extends StatefulWidget {
  const SentBackNote({super.key, required this.canEdit, required this.kind, required this.id, required this.chain});
  final bool canEdit;
  final String kind;
  final String id;
  final List<Place> chain;
  @override
  State<SentBackNote> createState() => _SentBackNoteState();
}

class _SentBackNoteState extends State<SentBackNote> {
  Json? _fixer;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant SentBackNote old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id) _load();
  }

  Future<void> _load() async {
    try {
      final h = await api.holds(widget.kind, widget.id);
      if (mounted) setState(() => _fixer = listOf(h['fix']).firstOrNull);
    } catch (_) {
      // Who is fixing is a hint; the save itself is refused while someone else holds it.
    }
  }

  bool get _mine {
    final me = session.me?.s('id') ?? session.account?.s('id');
    return me != null && _fixer?.s('staff') == me;
  }

  Future<void> _release() async {
    final f = _fixer;
    if (f == null) return;
    setState(() => _busy = true);
    try {
      await api.release(widget.kind, widget.id, 1, staff: _mine ? null : f.s('staff'));
      toast(_mine ? 'You stopped fixing this' : '${holderNames([f])} no longer holds it');
      if (mounted) setState(() => _fixer = null);
    } catch (e) {
      toast(errorText(e), bad: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = _fixer;
    final mine = _mine;
    final canRelease = f != null && (mine || session.can('reviews', 'release holds', widget.chain));
    final text = f != null
        ? (mine
              ? 'Reviewers sent this version back. You are fixing it until ${dateTime(f.n('expires'))}; saving a new version ends that.'
              : 'Reviewers sent this version back. ${holderNames([f])} is fixing it until ${dateTime(f.n('expires'))}.')
        : widget.canEdit
        ? 'Reviewers sent this version back. Save a new version with the changes to submit again.'
        : 'Reviewers sent this version back. It needs a new version before it can be reviewed again.';
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Ex.amberSoft, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(f != null && !mine ? LucideIcons.lock : LucideIcons.undo2, size: 18, color: Ex.amberInk),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: Ex.text(size: 13.5, color: Ex.amberInk)),
          ),
          if (canRelease) ...[
            const SizedBox(width: 8),
            Tip(icon: LucideIcons.lockOpen, label: 'Release', hint: mine ? 'Stop fixing' : 'Release their hold', size: 16, onPressed: _busy ? null : _release),
          ],
        ],
      ),
    );
  }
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
  const _Triangle();
  final Color color = Ex.ink;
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

/// Lesson and question content are drawn by the shared renderer in eduxal_core (package:eduxal_core/content.dart),
/// so Console, the school app and the papers look the same. Media come from the lesson's media files.
Future<Uint8List?> loadMedia(String lesson, String id) async {
  try {
    return await api.media(lesson, id);
  } catch (_) {
    return null;
  }
}

/// Lets a lesson video offer "Record voice" under it: set by the lesson page where the person may edit the lesson.
class VoiceHooks extends InheritedWidget {
  const VoiceHooks({super.key, required this.record, required super.child});
  final void Function(String videoId)? record;
  static void Function(String videoId)? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<VoiceHooks>()?.record;
  @override
  bool updateShouldNotify(VoiceHooks old) => old.record != record;
}

/// Lesson videos play in place (core LessonPlayer: the video's shape, at most 70% of the screen high, controls and
/// full screen; Windows and Linux through fvp); the editor's own tiles stay posters (MediaVideo). Where the person
/// may edit the lesson, a "Record voice" button sits under the video.
Widget videoTile(BuildContext context, String lesson, cx.Media video, cx.Media? poster) {
  final player = cx.LessonPlayer(key: ValueKey('video:${video.id}'), load: loadMedia, lesson: lesson, video: video, poster: poster);
  final record = VoiceHooks.of(context);
  if (record == null) return player;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      player,
      Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        child: Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () => record(video.id),
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
            icon: const Icon(LucideIcons.mic, size: 18),
            label: Text(video.narrated ? 'Record voice again' : 'Record voice'),
          ),
        ),
      ),
    ],
  );
}

class LessonView extends StatelessWidget {
  const LessonView({super.key, required this.doc, this.other});
  final LessonDoc doc;
  final LessonDoc? other;
  @override
  Widget build(BuildContext context) {
    final o = other;
    final json = writeLesson(doc);
    final blocks = json['blocks'] as List;
    final oblocks = o == null ? null : writeLesson(o)['blocks'] as List;
    final lesson = MediaScope.of(context) ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Block2(
          changed: o != null && o.title != doc.title,
          child: Text(doc.title.isEmpty ? 'Untitled lesson' : doc.title, style: Ex.heading(size: 22, weight: FontWeight.w800)),
        ),
        if (doc.blocks.isEmpty && doc.objectives.isEmpty) Text('Nothing in this version yet.', style: Ex.text(color: Ex.muted)),
        cx.LessonView(
          lesson: cx.Lesson.of(json),
          id: lesson,
          load: loadMedia,
          video: videoTile,
          openSource: (u) => launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication).ignore(),
          changed: oblocks == null
              ? const {}
              : {
                  for (var i = 0; i < blocks.length; i++)
                    if (i >= oblocks.length || !sameJson(blocks[i], oblocks[i])) i,
                },
        ),
        if (o != null && o.blocks.length > doc.blocks.length)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text('${n(o.blocks.length - doc.blocks.length)} more block(s) on the other side.', style: Ex.mutedSmall),
          ),
      ],
    );
  }
}

class QuestionView extends StatelessWidget {
  const QuestionView({super.key, required this.doc, this.other, this.answers = true});
  final QuestionDoc doc;
  final QuestionDoc? other;

  /// Show model answers and marking points (reviewers and authors); off for a candidate's view.
  final bool answers;
  @override
  Widget build(BuildContext context) {
    final o = other;
    final json = writeQuestion(doc), oj = o == null ? null : writeQuestion(o);
    final parts = json['parts'] as List, oparts = oj?['parts'] as List?;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        cx.QuestionView(
          q: cx.Question.of(json),
          lesson: MediaScope.of(context),
          load: loadMedia,
          answers: answers,
          stemChanged: oj != null && !sameJson([json['stem'], json['figures']], [oj['stem'], oj['figures']]),
          changedParts: oparts == null
              ? const {}
              : {
                  for (var i = 0; i < parts.length; i++)
                    if (i >= oparts.length || !sameJson(parts[i], oparts[i])) i,
                },
        ),
        if (o != null && o.parts.length > doc.parts.length)
          Text('${n(o.parts.length - doc.parts.length)} more part(s) on the other side.', style: Ex.mutedSmall),
        const SizedBox(height: 10),
        Text(
          'Total: ${marksText(doc.marks)}',
          style: Ex.text(size: 13.5, weight: FontWeight.w700, color: Ex.ink2),
        ),
      ],
    );
  }
}

/// Either kind of content, optionally against another version (changed parts are marked).
class ContentView extends StatelessWidget {
  const ContentView({super.key, required this.kind, required this.content, this.other, this.title, this.qkind, this.marks, this.dense = false, this.lesson});

  /// The lesson whose media the content uses (the item itself for lessons).
  final String? lesson;
  final bool dense;
  final String kind;
  final Json? content;
  final Json? other;
  final String? title;
  final int? qkind;
  final int? marks;
  @override
  Widget build(BuildContext context) => MediaScope(
    lesson: lesson ?? MediaScope.of(context),
    child: DocCard(
      dense: dense,
      child: kind == 'lessons'
          ? LessonView(doc: readLesson(content, title ?? ''), other: other == null ? null : readLesson(other, title ?? ''))
          : QuestionView(doc: readQuestion(content), other: other == null ? null : readQuestion(other)),
    ),
  );
}

/// Two versions next to each other (stacked on narrow screens); parts that differ are marked.
class SideBySide extends StatelessWidget {
  const SideBySide({super.key, required this.kind, required this.left, required this.right, this.title, this.qkind, this.lesson});
  final String? lesson;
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
        ContentView(kind: kind, content: a.$2, other: b.$2, title: title, qkind: qkind, dense: true, lesson: lesson),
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
        if (_allowed('request changes')) ...[Tip(icon: Icons.undo, label: 'Revise', onPressed: _busy ? null : () => _decide(1)), const SizedBox(width: 8)],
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
            '${ai ? (v.s('author_name') == null ? 'Claude (AI)' : '${v.s('author_name')} with Claude (AI)') : v.s('author_name') ?? 'Unknown author'} · ${ago(v.n('created'))} · ${size < 1024 ? '${n(size)} B' : '${(size / 1024).toStringAsFixed(1)} KB'}',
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
    );
  }
}
