// AI content (Dec 29): the platform setting that decides whether what the AI writes through the Claude connector
// waits for three approvals (Review, the default) or goes to production at once (Direct); the labels for content
// published without review; and the offer to mark comments from schools fixed after a new version goes live.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../session.dart';
import 'content_doc.dart' show forget;
import 'content_widgets.dart' show ToneIcon;

/// What the person reads before switching to Direct and back (from System's own wording).
const directConfirm =
    'From now on, lessons and questions the AI writes through the Claude connector are published to schools at once, without review. '
    'They stay marked as written by AI and published without review, and you can send each back to review. What is waiting in review stays waiting.';
const reviewConfirm = 'New AI content will wait for three approvals again. What was already published stays published.';
const connectorMissing = 'Direct cannot be switched on yet: the Claude connector is not set up.';

bool get canSetAiContent => session.canAny('platform', 'set AI content');

class AiContentPage extends StatefulWidget {
  const AiContentPage({super.key});
  @override
  State<AiContentPage> createState() => _AiContentPageState();
}

class _AiContentPageState extends State<AiContentPage> {
  int _round = 0;

  Future<(Json, List<Json>)> _load() async {
    final s = await api.aiContent();
    final audit = canSetAiContent ? await api.aiContentAudit().catchError((_) => <Json>[]) : <Json>[];
    return (s, audit);
  }

  Future<void> _change(bool direct) async {
    final ok = await openForm(
      context,
      title: direct ? 'Publish AI content at once?' : 'Back to review?',
      intro: direct ? directConfirm : reviewConfirm,
      submit: direct ? 'Direct' : 'Review',
      danger: direct,
      onSubmit: (_) async {
        try {
          await api.setAiContent(direct ? 'direct' : 'review');
        } on ApiError catch (e) {
          if (e.code == 'connector_not_ready') throw connectorMissing;
          rethrow;
        }
      },
    );
    if (ok && mounted) {
      forget();
      toast(direct ? 'Direct: AI content goes to schools at once' : 'Review: AI content waits for approval');
      setState(() => _round++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final pad = EdgeInsets.fromLTRB(wide ? 32 : 16, wide ? 28 : 8, wide ? 32 : 16, 24);
    return SessionBuilder(
      builder: (context) => Loads<(Json, List<Json>)>(
        key: ValueKey('ai$_round'),
        load: _load,
        loading: Padding(padding: pad, child: const Skeleton(rows: 3, height: 70)),
        builder: (context, d, reload) {
          final (s, audit) = d;
          final direct = s.s('mode') == 'direct';
          final by = s.obj('by');
          return ListView(
            padding: pad,
            children: [
              const PageHead(title: 'AI content', sub: 'What the AI writes through the Claude connector: wait for approval, or reach schools at once.'),
              Group(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 10,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text('Now', style: Ex.mutedSmall),
                            ToneChip(direct ? 'Direct: goes to production at once' : 'Review: needs approval', tone: direct ? Tone.wait : Tone.ok),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          direct
                              ? 'New lessons and questions from the AI reach schools as soon as they pass the checks. They are marked as written by AI and published without review.'
                              : 'New lessons and questions from the AI wait for the three approvals, like everything else. This is the normal setting.',
                          style: Ex.text(size: 14, color: Ex.muted, height: 1.45),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          s['updated'] == null
                              ? 'Never changed.'
                              : 'Changed by ${by?.s('name') ?? 'someone'} on ${dateTime(s.n('updated'))}.',
                          style: Ex.mutedSmall,
                        ),
                        if (s['connector'] == false) ...[
                          const SizedBox(height: 10),
                          Text(connectorMissing, style: Ex.text(size: 13.5, color: Ex.amberInk)),
                        ],
                      ],
                    ),
                  ),
                  if (canSetAiContent)
                    Material(
                      type: MaterialType.transparency,
                      child: SwitchListTile(
                        key: const Key('aiDirectSwitch'),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                        value: direct,
                        onChanged: (on) => _change(on),
                        title: const Text('Publish AI content at once'),
                        subtitle: Text(direct ? 'On: new AI content goes to schools at once.' : 'Off: it waits for approval.'),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text('Only Curriculum heads and administrators can change this.', key: const Key('aiReadOnly'), style: Ex.mutedSmall),
                    ),
                ],
              ),
              if (canSetAiContent) ...[
                const SectionTitle('Changes'),
                if (audit.isEmpty)
                  Text('Nobody has changed it yet.', style: Ex.mutedSmall)
                else
                  Group(
                    children: [
                      for (final a in audit)
                        LineTile(
                          dense: true,
                          leading: ToneIcon(a.s('to') == 'direct' ? LucideIcons.zap : Icons.rate_review_outlined, tone: a.s('to') == 'direct' ? Tone.wait : Tone.ok),
                          title: Text('${a.s('name') ?? 'Someone'} · ${_modeName(a.s('from'))} to ${_modeName(a.s('to'))}'),
                          subtitle: Text(dateTime(a.n('at'))),
                        ),
                    ],
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

String _modeName(String? m) => m == 'direct' ? 'Direct' : 'Review';

// ---------- content published without review ----------

/// The two labels on an AI version, in the order they are read.
List<Widget> aiLabels(Json v) => [
  if (v.s('source') == 'ai') const ToneChip('Written by AI', tone: Tone.info),
  if (v.b('direct')) const ToneChip('Published without review', tone: Tone.wait),
];

/// The live version was published without review: the labels, and for those who may publish two buttons,
/// Review (send it back to review) and Undo (return to the earlier version). [direct] is `direct` of the versions answer.
class DirectBar extends StatefulWidget {
  const DirectBar({super.key, required this.kind, required this.id, required this.direct, required this.canPublish, required this.onChanged});
  final String kind;
  final String id;
  final Json direct;
  final bool canPublish;
  final Future<void> Function() onChanged;
  @override
  State<DirectBar> createState() => _DirectBarState();
}

class _DirectBarState extends State<DirectBar> {
  bool _busy = false;
  String get _what => widget.kind == 'lessons' ? 'lesson' : 'question';
  bool get _nothingBefore => widget.direct['previous'] == null;

  Future<void> _go(String to) async {
    final back = to == 'review';
    final before = _nothingBefore
        ? 'Nothing was live before it, so schools will have no $_what until one is published.'
        : 'Schools get the earlier version of the $_what again.';
    await confirmAction(
      context,
      title: back ? 'Send back to review?' : 'Return to the earlier version?',
      body: back
          ? 'This version stops being live. $before It goes into review and needs three approvals to go live again.'
          : 'This version stops being live and stays as a draft. $before',
      action: back ? 'Review' : 'Undo',
      danger: !back,
      run: () async {
        setState(() => _busy = true);
        try {
          await api.undoDirect(widget.kind, widget.id, to);
          forget();
          toast(back ? 'Sent back to review' : 'Returned to the earlier version');
        } finally {
          if (mounted) setState(() => _busy = false);
        }
        await widget.onChanged();
      },
    );
  }

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('directBar'),
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Ex.amberSoft, borderRadius: BorderRadius.circular(12)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const ToneChip('Written by AI', tone: Tone.info),
            const ToneChip('Published without review', tone: Tone.wait),
            Text('Live since ${ago(widget.direct.n('created'))}', style: Ex.text(size: 13, color: Ex.amberInk)),
          ],
        ),
        if (widget.canPublish) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(key: const Key('directReview'), onPressed: _busy ? null : () => _go('review'), child: const Text('Review')),
              OutlinedButton(key: const Key('directUndo'), onPressed: _busy ? null : () => _go('earlier'), child: const Text('Undo')),
            ],
          ),
        ],
      ],
    ),
  );
}

// ---------- comments waiting for a fix ----------

/// After a new version went live: "Mark n comments fixed?" (Fixed / Not now). Returns true when they were marked.
Future<bool> offerFixed(BuildContext context, {required String kind, required String id, required int count}) async {
  if (count <= 0) return false;
  final yes = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text('Mark ${plural(count, 'comment')} fixed?', style: Ex.heading(size: 18)),
      content: Text(
        'Schools sent ${count == 1 ? 'this comment' : 'these comments'} about this ${kind == 'lessons' ? 'lesson' : 'question'} and you accepted ${count == 1 ? 'it' : 'them'}. The new version is live now. The teachers who wrote ${count == 1 ? 'it' : 'them'} are told it is fixed.',
        style: Ex.text(size: 14, color: Ex.muted, height: 1.45),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('Not now')),
        FilledButton(onPressed: () => Navigator.of(c).pop(true), child: const Text('Fixed')),
      ],
    ),
  );
  if (yes != true) return false;
  try {
    await api.fixComments(kind == 'lessons' ? 7 : 8, id);
    toast('Marked fixed');
    return true;
  } catch (e) {
    toastError(e);
    return false;
  }
}
