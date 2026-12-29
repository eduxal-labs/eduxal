// AI content (Dec 29): the platform setting that decides whether what the AI writes through the Claude connector
// waits for three approvals (Review, the default) or goes to production at once (Direct); the labels for content
// published without review; and the offer to mark comments from schools fixed after a new version goes live.

import 'dart:convert';

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../session.dart';
import 'content_doc.dart' show forget;
import 'ai_published.dart';
import 'content_widgets.dart' show ToneIcon;

/// What the person reads before switching to Direct or to AI decides, and back (from System's own wording).
const directConfirm =
    'From now on, lessons and questions the AI writes through the Claude connector are published to schools at once, without review. '
    'They stay marked as written by AI and published without review, and you can send each back to review. What is waiting in review stays waiting.';
const aiConfirm =
    'From now on the AI decides for each lesson or question it writes through the Claude connector: it publishes it to schools at once, with its reason and the checks it did, or it sends it to review. '
    'Nobody from our team reads what it publishes before schools get it. It is marked as checked by AI, not approved by people, and you can undo each one. What is waiting in review stays waiting.';
const reviewConfirm = 'New AI content will wait for three approvals again. What was already published stays published.';
const connectorMissing = 'Direct cannot be switched on yet: the Claude connector is not set up.';

/// The three choices: (mode, name, plain explanation).
const aiModes = <(String, String, String)>[
  ('review', 'Review', 'Everything the AI writes waits for three approvals from people. This is the safest choice.'),
  (
    'ai',
    'AI decides',
    'For each item the AI chooses: publish it to schools now, with its reason and the checks it did, or send it to review. People do not read what it publishes first, but you can undo it.',
  ),
  ('direct', 'Direct', 'Everything the AI writes reaches schools at once, without review and without the AI choosing.'),
];

String modeName(String? m) => switch (m) {
  'ai' => 'AI decides',
  'direct' => 'Direct',
  _ => 'Review',
};

bool get canSetAiContent => session.canAny('platform', 'set AI content');

class AiContentPage extends StatefulWidget {
  const AiContentPage({super.key});
  @override
  State<AiContentPage> createState() => _AiContentPageState();
}

class _AiContentPageState extends State<AiContentPage> {
  int _round = 0;
  final _limit = TextEditingController();
  String? _limitFor;

  @override
  void dispose() {
    _limit.dispose();
    super.dispose();
  }

  Future<(Json, List<Json>)> _load() async {
    final s = await api.aiContent();
    final audit = canSetAiContent ? await api.aiContentAudit().catchError((_) => <Json>[]) : <Json>[];
    return (s, audit);
  }

  Future<void> _change(String mode) async {
    final risky = mode != 'review';
    final ok = await openForm(
      context,
      title: switch (mode) {
        'ai' => 'Let the AI decide?',
        'direct' => 'Publish AI content at once?',
        _ => 'Back to review?',
      },
      intro: switch (mode) {
        'ai' => aiConfirm,
        'direct' => directConfirm,
        _ => reviewConfirm,
      },
      submit: modeName(mode),
      danger: risky,
      onSubmit: (_) async {
        try {
          await api.setAiContent(mode);
        } on ApiError catch (e) {
          if (e.code == 'connector_not_ready') throw connectorMissing;
          rethrow;
        }
      },
    );
    if (ok && mounted) {
      forget();
      toast(switch (mode) {
        'ai' => 'AI decides: it publishes or sends to review',
        'direct' => 'Direct: AI content goes to schools at once',
        _ => 'Review: AI content waits for approval',
      });
      setState(() => _round++);
    }
  }

  Future<void> _saveLimit(String mode) async {
    final v = int.tryParse(_limit.text.trim());
    if (v == null || v < 1 || v > 100000) {
      toast('Write a whole number from 1 to 100000');
      return;
    }
    try {
      await api.setAiContent(mode, hourlyLimit: v);
      toast('Saved: up to ${plural(v, 'item')} an hour');
      if (mounted) setState(() => _round++);
    } catch (e) {
      toastError(e);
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
          final mode = const ['ai', 'direct'].contains(s.s('mode')) ? s.str('mode') : 'review';
          final by = s.obj('by');
          final limit = s.n('hourly_limit');
          if (limit != null && _limitFor != '$_round:$limit') {
            _limitFor = '$_round:$limit';
            _limit.text = '$limit';
          }
          return ListView(
            padding: pad,
            children: [
              const PageHead(title: 'AI content', sub: 'What the AI writes through the Claude connector: wait for approval, let the AI decide, or reach schools at once.'),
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
                            ToneChip(switch (mode) {
                              'direct' => 'Direct: goes to production at once',
                              'ai' => 'AI decides: it publishes or sends to review',
                              _ => 'Review: needs approval',
                            }, tone: mode == 'review' ? Tone.ok : Tone.wait),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (!canSetAiContent) ...[
                          Text(aiModes.firstWhere((m) => m.$1 == mode).$3, style: Ex.text(size: 14, color: Ex.muted, height: 1.45)),
                          const SizedBox(height: 10),
                        ],
                        Text(s['updated'] == null ? 'Never changed.' : 'Changed by ${by?.s('name') ?? 'someone'} on ${dateTime(s.n('updated'))}.', style: Ex.mutedSmall),
                        if (s['connector'] == false) ...[const SizedBox(height: 10), Text(connectorMissing, style: Ex.text(size: 13.5, color: Ex.amberInk))],
                      ],
                    ),
                  ),
                  if (canSetAiContent)
                    for (final m in aiModes)
                      Material(
                        type: MaterialType.transparency,
                        child: ListTile(
                          key: Key('aiMode:${m.$1}'),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                          selected: mode == m.$1,
                          leading: Icon(mode == m.$1 ? LucideIcons.circleDot : LucideIcons.circle),
                          title: Text(m.$2),
                          subtitle: Text(m.$3),
                          onTap: mode == m.$1 ? null : () => _change(m.$1),
                        ),
                      )
                  else
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text('Only Curriculum heads and administrators can change this.', key: const Key('aiReadOnly'), style: Ex.mutedSmall),
                    ),
                ],
              ),
              if (limit != null) ...[
                const SectionTitle('Hourly limit'),
                Group(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'The most items the AI may publish by itself in one hour (AI decides and Direct). Past it, nothing more is published until the hour passes; items go to review instead.',
                            style: Ex.text(size: 14, color: Ex.muted, height: 1.45),
                          ),
                          const SizedBox(height: 10),
                          if (canSetAiContent)
                            Wrap(
                              spacing: 10,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                SizedBox(
                                  width: 140,
                                  child: TextField(
                                    key: const Key('aiLimit'),
                                    controller: _limit,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(isDense: true, border: OutlineInputBorder(), suffixText: 'an hour'),
                                  ),
                                ),
                                OutlinedButton(key: const Key('aiLimitSave'), onPressed: () => _saveLimit(mode), child: const Text('Save')),
                              ],
                            )
                          else
                            Text(
                              'Up to ${plural(limit, 'item')} an hour.',
                              key: const Key('aiLimitText'),
                              style: Ex.text(size: 14, weight: FontWeight.w600),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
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
                          leading: ToneIcon(a.s('to') == 'review' ? Icons.rate_review_outlined : LucideIcons.zap, tone: a.s('to') == 'review' ? Tone.ok : Tone.wait),
                          title: Text(
                            a.s('what') == 'ai_hourly_limit'
                                ? '${a.s('name') ?? 'Someone'} · hourly limit ${a.s('from') ?? '—'} to ${a.s('to') ?? '—'}'
                                : '${a.s('name') ?? 'Someone'} · ${modeName(a.s('from'))} to ${modeName(a.s('to'))}',
                          ),
                          subtitle: Text(dateTime(a.n('at'))),
                        ),
                    ],
                  ),
              ],
              if (session.canAny('platform', 'view')) ...[const SectionTitle('Published by AI'), AiPublishedList(key: ValueKey('pub$_round'))],
            ],
          );
        },
      ),
    );
  }
}

// ---------- content published without review ----------

/// The labels on an AI version, in the order they are read.
List<Widget> aiLabels(Json v) => [
  if (v.s('source') == 'ai') const ToneChip('Written by AI', tone: Tone.info),
  if (v.s('mode') == 'ai') const ToneChip('Checked by AI', tone: Tone.wait) else if (v.b('direct')) const ToneChip('Published without review', tone: Tone.wait),
];

// ---------- who approved what is live (field `approval` of lessons and questions) ----------

/// The label for `approval`: 'ai' Checked by AI, 'direct' Published without review, 'people' Approved by people; null for none or unknown.
Label? approvalLabel(String? a) => switch (a) {
  'ai' => ('Checked by AI', Tone.wait),
  'direct' => ('Published without review', Tone.wait),
  'people' => ('Approved by people', Tone.ok),
  _ => null,
};

/// The chip for an item's `approval` (nothing when none).
class ApprovalChip extends StatelessWidget {
  const ApprovalChip(this.approval, {super.key});
  final String? approval;
  @override
  Widget build(BuildContext context) {
    final l = approvalLabel(approval);
    return l == null ? const SizedBox.shrink() : ToneChip(l.$1, tone: l.$2, key: Key('approval:$approval'));
  }
}

const approvalOptions = <(String, String)>[('', 'All'), ('ai', 'Checked by AI'), ('people', 'Approved by people'), ('direct', 'Published without review')];

/// Keeps the items whose `approval` is [value] ('' keeps all).
List<Json> filterApproval(List<Json> items, String value) => value.isEmpty ? items : items.where((x) => x.s('approval') == value).toList();

/// The filter of a list of lessons or questions, as choices in a row; shown only when the list has something to tell apart (or a filter is on).
Widget approvalFilter(List<Json>? items, String value, ValueChanged<String> onChanged) {
  final has = {for (final x in items ?? const <Json>[]) x.s('approval')};
  if (value.isEmpty && !has.any((a) => a != null)) return const SizedBox.shrink();
  return Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        for (final o in approvalOptions)
          if (o.$1.isEmpty || o.$1 == value || has.contains(o.$1))
            ChoiceChip(key: Key('approvalFilter:${o.$1}'), selected: value == o.$1, onSelected: (_) => onChanged(o.$1), label: Text(o.$2)),
      ],
    ),
  );
}

/// `checks` of an AI decision: a JSON string (or already a map) { claimed: [...], verified: [...] }.
({List<String> claimed, List<String> verified}) readChecks(Object? raw) {
  Object? m = raw;
  if (raw is String) {
    try {
      m = jsonDecode(raw);
    } catch (_) {
      m = null;
    }
  }
  List<String> list(Object? x) => x is List
      ? [
          for (final e in x)
            if (e != null && '$e'.isNotEmpty) '$e',
        ]
      : const [];
  return m is Map ? (claimed: list(m['claimed']), verified: list(m['verified'])) : (claimed: const [], verified: const []);
}

/// Why the AI published this and what was checked, kept apart: what the AI says it checked, and what the system checked.
class AiReason extends StatelessWidget {
  const AiReason({super.key, required this.reason, required this.checks});
  final String? reason;
  final Object? checks;
  @override
  Widget build(BuildContext context) {
    final c = readChecks(checks);
    Widget block(String title, List<String> xs, Key k) => Padding(
      key: k,
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Ex.text(size: 13, weight: FontWeight.w700, color: Ex.amberInk),
          ),
          for (final x in xs) Text('• $x', style: Ex.text(size: 13, color: Ex.ink2, height: 1.4)),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (reason != null && reason!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Why the AI published it',
            style: Ex.text(size: 13, weight: FontWeight.w700, color: Ex.amberInk),
          ),
          Text(
            reason!,
            key: const Key('aiReason'),
            style: Ex.text(size: 13.5, color: Ex.ink2, height: 1.4),
          ),
        ],
        if (c.claimed.isNotEmpty) block('What the AI says it checked', c.claimed, const Key('aiClaimed')),
        if (c.verified.isNotEmpty) block('What the system checked', c.verified, const Key('aiVerified')),
      ],
    );
  }
}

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
  bool get _byAi => widget.direct.s('mode') == 'ai';

  Future<void> _go(String to) async {
    final back = to == 'review';
    final before = _nothingBefore ? 'Nothing was live before it, so schools will have no $_what until one is published.' : 'Schools get the earlier version of the $_what again.';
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
            if (_byAi) const ToneChip('Checked by AI', tone: Tone.wait) else const ToneChip('Published without review', tone: Tone.wait),
            Text('Live since ${ago(widget.direct.n('created'))}', style: Ex.text(size: 13, color: Ex.amberInk)),
          ],
        ),
        if (_byAi)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Checked by the AI, not approved by people. Nobody read it before schools got it.',
              key: const Key('aiNotPeople'),
              style: Ex.text(size: 13, color: Ex.amberInk),
            ),
          ),
        AiReason(reason: widget.direct.s('reason'), checks: widget.direct['checks']),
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
