// One application of an opening: the candidate, their CV, interviews with panel scorecards, marking
// trials and the offer. Every change answers the whole application, which replaces what is shown.

import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart';
import 'package:flutter/gestures.dart';
import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../labels.dart';
import '../names.dart';
import '../session.dart';
import 'hiring_trial.dart';
import 'blocks.dart';
import 'staff_shared.dart';

class ApplicationPanel extends StatefulWidget {
  const ApplicationPanel({super.key, required this.id, required this.opening, required this.onChanged, required this.onLeave});
  final String id;
  final Fetched<Json> opening;
  final VoidCallback onChanged;

  /// Closes the panel before going to another page.
  final VoidCallback onLeave;
  @override
  State<ApplicationPanel> createState() => _ApplicationPanelState();
}

class _ApplicationPanelState extends State<ApplicationPanel> {
  late final _app = Fetched(() => api.application(widget.id));
  bool _busy = false;

  @override
  void dispose() {
    _app.dispose();
    super.dispose();
  }

  void _changed(Json r, String text) {
    _app.set(r);
    toast(text);
    widget.onChanged();
  }

  /// Runs one change at a time, with errors as toasts.
  Future<void> _act(Future<Json> Function() work, String text) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      _changed(await work(), text);
    } catch (e) {
      toastError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Asks first; `work` answers the application.
  Future<void> _confirm({required String title, String? body, required String action, required Future<Json> Function() work, required String text}) async {
    Json? r;
    final ok = await confirmAction(context, title: title, body: body, action: action, run: () async => r = await work());
    if (ok && r != null) _changed(r!, text);
  }

  Future<void> _reject(Json a, Json o) => _confirm(
    title: 'Reject ${a.str('user_name')}?',
    body:
        'They leave the pipeline for ${o.str('title')}.${a.obj('offer')?.i('status') == 1 ? ' Their offer is withdrawn.' : ''} '
        'Scheduled interviews are cancelled. This cannot be undone; they can apply to other openings.',
    action: 'Reject',
    work: () => api.reject(a.str('id')),
    text: '${a.str('user_name')} rejected',
  );

  Future<void> _offer(Json a, Json o) async {
    Json? r;
    final starts = DateTime.now().add(const Duration(days: 14));
    final ok = await openForm(
      context,
      title: 'Offer ${a.str('user_name')} the role',
      intro: 'Sent at once. They accept or decline in the Eduxal app; accepting makes them staff in this department with the title below.',
      submit: 'Send offer',
      fields: [
        FieldSpec('title', 'Job title', required: true, max: 120, value: o.str('title')),
        const FieldSpec('pay', 'Pay', type: FieldType.money, required: true, placeholder: '45000.00', max: 16),
        FieldSpec('currency', 'Currency', required: true, max: 3, value: a.obj('offer')?.s('currency') ?? 'KES', placeholder: 'KES'),
        FieldSpec(
          'unit',
          'Per',
          type: FieldType.select,
          required: true,
          value: '0',
          options: [
            for (final u in [0, 1, 2]) ('$u', payUnit[u]!),
          ],
        ),
        FieldSpec('starts', 'Starts', type: FieldType.date, required: true, value: DateTime(starts.year, starts.month, starts.day).millisecondsSinceEpoch),
      ],
      onSubmit: (v) async {
        final pay = toCents(v.text('pay') ?? '');
        if (pay == null || pay < 0) throw bad('Enter the pay as a number, such as 45000 or 450.50');
        final currency = (v.text('currency') ?? '').toUpperCase();
        if (!RegExp(r'^[A-Z]{3}$').hasMatch(currency)) throw bad('Currency is a 3-letter code such as KES');
        r = await api.makeOffer(a.str('id'), {
          'title': v.text('title'),
          'pay': pay,
          'currency': currency,
          'unit': int.parse(v.text('unit')!),
          'starts': v.ms('starts'),
        });
      },
    );
    if (ok && r != null) _changed(r!, 'Offer sent');
  }

  Future<void> _withdrawOffer(Json a) => _confirm(
    title: 'Withdraw the offer?',
    body: '${a.str('user_name')} can no longer accept it and goes back to the interview stage. You can make a new offer later.',
    action: 'Withdraw offer',
    work: () => api.withdrawOffer(a.obj('offer')!.str('id')),
    text: 'Offer withdrawn',
  );

  Future<void> _interview(Json a, [Json? iv]) async {
    final r = await showSheet<(Json, String)>(context, (c) => InterviewForm(app: a, interview: iv));
    if (r != null) _changed(r.$1, r.$2);
  }

  Future<void> _trial(Json a, Json o) async {
    final r = await showSheet<Json>(context, (c) => TrialForm(app: a, opening: o), maxWidth: 640);
    if (r != null) _changed(r, 'Trial set. The candidate sees it in the app.');
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.opening, session]),
    builder: (context, _) {
      final o = widget.opening.data;
      if (o == null) return const Padding(padding: EdgeInsets.all(20), child: Skeleton(rows: 6, height: 44));
      return FetchedView<Json>(fetched: _app, rows: 6, height: 44, builder: (c, a) => _body(a, o));
    },
  );

  Widget _body(Json a, Json o) {
    final chain = session.departmentChain(o.str('department'));
    final stage = a.i('stage');
    final offer = a.obj('offer');
    final canReject = stage <= 3 && session.can('applications', 'reject', chain);
    final canSchedule = stage <= 2 && session.can('interviews', 'schedule', chain);
    final canTrial = (stage == 1 || stage == 2) && session.can('trials', 'assign', chain);
    final canOffer = (stage == 1 || stage == 2) && session.can('offers', 'make', chain) && (offer == null || offer.i('status') >= 3);
    // The next step of the pipeline, as the labelled button.
    final (String, IconData, VoidCallback)? main = stage == 0 && session.can('applications', 'shortlist', chain)
        ? ('Shortlist', LucideIcons.check, () => _act(() => api.shortlist(a.str('id')), '${a.str('user_name')} shortlisted'))
        : stage == 1 && canSchedule
        ? ('Schedule interview', LucideIcons.calendar, () => _interview(a))
        : stage == 2 && canOffer
        ? ('Make offer', LucideIcons.send, () => _offer(a, o))
        : null;
    final interviews = a.list('interviews');
    final trials = a.list('trials');
    return PanelBody(
      children: [
        PanelHead(
          leading: PersonAvatar(name: a.str('user_name'), id: a.s('user'), photo: a.n('photo'), size: 56),
          title: a.str('user_name'),
          lines: [
            // One run of text, so it wraps as the web's line does.
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: a.str('phone'),
                    recognizer: TapGestureRecognizer()..onTap = () => launchUrl(Uri(scheme: 'tel', path: a.str('phone'))),
                  ),
                  TextSpan(text: ' · applied ${date(a.n('created'))}'),
                ],
              ),
            ),
          ],
          chips: [
            StatusChip(label(stageStatus, stage)),
            if (a.s('license') != null) ToneChip('Licence ${a.str('license')}${a.s('issuer') != null ? ' · ${a.str('issuer')}' : ''}'),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: isWide(context) ? Alignment.centerLeft : Alignment.centerRight,
                  child: TipGroup(
                  tips: [
                    Tip(
                      icon: LucideIcons.fileText,
                      label: 'View CV',
                      onPressed: () => showSheet<void>(context, (c) => CvView(app: a), maxWidth: 760),
                    ),
                    if (canSchedule && main?.$1 != 'Schedule interview')
                      Tip(icon: LucideIcons.calendar, label: 'Schedule an interview', onPressed: _busy ? null : () => _interview(a)),
                    if (canTrial) Tip(icon: LucideIcons.target, label: 'Set a marking trial', onPressed: _busy ? null : () => _trial(a, o)),
                    if (canOffer && main?.$1 != 'Make offer') Tip(icon: LucideIcons.send, label: 'Make an offer', onPressed: _busy ? null : () => _offer(a, o)),
                    if (canReject) Tip(icon: LucideIcons.ban, label: 'Reject', danger: true, onPressed: _busy ? null : () => _reject(a, o)),
                  ],
                  ),
                ),
              ),
              if (main != null) FilledButton.icon(onPressed: _busy ? null : main.$3, icon: Icon(main.$2, size: 16), label: Text(main.$1)),
            ],
          ),
        ),
        if (stage == 3) Hint('Waiting for ${a.str('user_name')} to accept or decline the offer in the app.', icon: LucideIcons.clock),
        if (stage == 4)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(LucideIcons.check, size: 14, color: Ex.muted),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: Ex.mutedSmall,
                      children: [
                        TextSpan(text: 'Hired: ${a.str('user_name')} is staff in ${o.str('department_name')}.'),
                        if (session.canAny('staff', 'view')) ...[
                          const TextSpan(text: ' '),
                          TextSpan(
                            text: 'Open their staff record',
                            style: const TextStyle(color: Ex.tealInk, decoration: TextDecoration.underline, decorationColor: Ex.tealInk),
                            recognizer: TapGestureRecognizer()
                              ..onTap = () {
                                widget.onLeave();
                                context.go('/staff/${a.str('user')}');
                              },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (offer != null)
          DrawerBlock(
            title: 'Offer',
            children: [
              LineItem(
                last: true,
                leading: RowIcon(LucideIcons.banknote, tone: offer.i('status') == 2 ? Tone.ok : (offer.i('status') == 1 ? Tone.wait : Tone.off), size: 36),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StatusChip(label(offerStatus, offer.n('status'))),
                    if (offer.i('status') == 1 && session.can('offers', 'withdraw', chain)) ...[
                      const SizedBox(width: 10),
                      Tip(icon: LucideIcons.undo2, label: 'Withdraw offer', size: 16, onPressed: _busy ? null : () => _withdrawOffer(a)),
                    ],
                  ],
                ),
                children: [
                  Text(offer.str('title'), style: Ex.text(size: 15, weight: FontWeight.w600)),
                  Text(
                    '${money(offer.i('pay'), offer.str('currency'))} per ${payUnit[offer.i('unit')] ?? 'unit'} · starts ${date(offer.n('starts'))}',
                    style: Ex.mutedSmall,
                  ),
                  Text(
                    '${offer.s('staff_name') != null ? 'By ${offer.str('staff_name')} · ' : ''}${offer.i('status') == 1 ? 'sent' : 'updated'} ${ago(offer.n('updated'))}',
                    style: Ex.mutedSmall,
                  ),
                ],
              ),
            ],
          ),
        DrawerBlock(
          title: 'Interviews',
          count: interviews.isEmpty ? null : interviews.length,
          empty: canSchedule ? 'None yet. Schedule one with the calendar button.' : 'None.',
          children: [
            for (final i in interviews)
              InterviewCard(
                i: i,
                chain: chain,
                done: stage >= 4,
                busy: _busy,
                onEdit: () => _interview(a, i),
                onStatus: (status, text) => _act(() => api.updateInterview(i.str('id'), {'status': status}), text),
                onCancel: () => _confirm(
                  title: 'Cancel this interview?',
                  body: '${interviewKind[i.i('kind')]} on ${dateTime(i.n('starts'))}. Submitted scorecards are kept.',
                  action: 'Cancel interview',
                  work: () => api.updateInterview(i.str('id'), {'status': 3}),
                  text: 'Interview cancelled',
                ),
                onScored: (r) => _changed(r, 'Scorecard saved'),
              ),
          ],
        ),
        DrawerBlock(
          title: 'Marking trials',
          count: trials.isEmpty ? null : trials.length,
          sub: Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text('A real question with errors planted in it; the candidate marks it and lists what is wrong.', style: Ex.mutedSmall),
          ),
          children: [
            if (trials.isEmpty) Text(canTrial ? 'None yet. Set one with the target button.' : 'None.', style: Ex.mutedSmall),
            for (final (k, t) in trials.indexed) TrialCard(t: t, n: k + 1, chain: chain, onChanged: _changed),
          ],
        ),
      ],
    );
  }
}

// ---------- CV ----------

/// What the CV file is, from its first bytes (the API sends PDF, Word, JPEG or PNG).
({String ext, bool image}) cvKind(Uint8List b) {
  bool starts(List<int> sig) => b.length >= sig.length && [for (var k = 0; k < sig.length; k++) b[k] == sig[k]].every((x) => x);
  if (starts([0x25, 0x50, 0x44, 0x46])) return (ext: 'pdf', image: false);
  if (starts([0xFF, 0xD8, 0xFF])) return (ext: 'jpg', image: true);
  if (starts([0x89, 0x50, 0x4E, 0x47])) return (ext: 'png', image: true);
  if (starts([0xD0, 0xCF, 0x11, 0xE0])) return (ext: 'doc', image: false);
  return (ext: 'docx', image: false);
}

class CvView extends StatefulWidget {
  const CvView({super.key, required this.app});
  final Json app;
  @override
  State<CvView> createState() => _CvViewState();
}

class _CvViewState extends State<CvView> {
  late Future<Uint8List> _file = api.cv(widget.app.str('id'));

  String _name(String ext) => 'cv-${widget.app.str('user_name').trim().replaceAll(RegExp(r'\s+'), '-').toLowerCase()}.$ext';

  /// Writes the file to the temporary folder and opens it in the system viewer.
  Future<void> _open(Uint8List bytes, String ext) async {
    try {
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}${Platform.pathSeparator}${_name(ext)}');
      await f.writeAsBytes(bytes, flush: true);
      if (!await launchUrl(Uri.file(f.path))) toast('Could not open the CV here. Save a copy instead.', bad: true);
    } catch (_) {
      toast('Could not open the CV here. Save a copy instead.', bad: true);
    }
  }

  Future<void> _save(Uint8List bytes, String ext) async {
    try {
      final path = await FilePicker.platform.saveFile(dialogTitle: 'Save the CV', fileName: _name(ext), bytes: bytes);
      if (path != null) toast('CV saved');
    } catch (e) {
      toast('Could not save the CV.', bad: true);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(22, 18, 14, 18),
    child: FutureBuilder<Uint8List>(
      future: _file,
      builder: (c, s) {
        final bytes = s.data;
        final kind = bytes == null ? null : cvKind(bytes);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('${widget.app.str('user_name')}’s CV', style: Ex.heading(size: 19), overflow: TextOverflow.ellipsis),
                ),
                IconButton(tooltip: 'Close', onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close)),
              ],
            ),
            const SizedBox(height: 10),
            if (s.hasError)
              ErrorState(error: s.error, retry: () => setState(() => _file = api.cv(widget.app.str('id'))))
            else if (bytes == null)
              const Skeleton(rows: 3, height: 80)
            else ...[
              if (kind!.image)
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.6),
                  child: InteractiveViewer(child: Image.memory(bytes, fit: BoxFit.contain)),
                )
              else
                EmptyState(
                  icon: Icons.description_outlined,
                  title: kind.ext == 'pdf' ? 'A PDF document' : 'A Word document',
                  body: 'It opens in your ${kind.ext == 'pdf' ? 'PDF viewer' : 'word processor'}. ${plural((bytes.length / 1024).ceil(), 'KB', 'KB')}.',
                ),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 10,
                runSpacing: 10,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _save(bytes, kind.ext),
                    icon: const Icon(Icons.download_outlined, size: 18),
                    label: const Text('Save a copy'),
                  ),
                  FilledButton.icon(onPressed: () => _open(bytes, kind.ext), icon: const Icon(Icons.open_in_new, size: 18), label: const Text('Open')),
                ],
              ),
            ],
          ],
        );
      },
    ),
  );
}

// ---------- interviews ----------

class InterviewCard extends StatefulWidget {
  const InterviewCard({
    super.key,
    required this.i,
    required this.chain,
    required this.done,
    required this.busy,
    required this.onEdit,
    required this.onStatus,
    required this.onCancel,
    required this.onScored,
  });
  final Json i;
  final List<Place> chain;

  /// Hired, rejected or withdrawn: nothing left to change.
  final bool done;
  final bool busy;
  final VoidCallback onEdit;
  final void Function(int status, String text) onStatus;
  final VoidCallback onCancel;
  /// The caller saved their scorecard: the application as it is now.
  final ValueChanged<Json> onScored;

  @override
  State<InterviewCard> createState() => _InterviewCardState();
}

class _InterviewCardState extends State<InterviewCard> {
  /// As the web: the scorecard opens inside the card, not in a dialog.
  bool _scoring = false;

  @override
  Widget build(BuildContext context) {
    final InterviewCard(:i, :chain, :done, :busy, :onEdit, :onStatus, :onCancel) = widget;
    final me = myId(session.account);
    final panel = i.list('panel');
    final mine = panel.where((p) => p.str('staff') == me).firstOrNull;
    final status = i.i('status');
    final now = DateTime.now().millisecondsSinceEpoch;
    final soon = status == 0 && i.i('starts') + i.i('minutes') * 60000 > now;
    final submitted = panel.where((p) => p.i('submitted') > 0).length;
    final open = status == 0 && !done;
    final actions = <Tip>[
      if (open)
        Tip(
          icon: LucideIcons.link,
          label: 'Join the meeting',
          size: 16,
          onPressed: () => launchUrl(Uri.parse(i.str('link')), mode: LaunchMode.externalApplication),
        ),
      if (open && session.can('interviews', 'reschedule', chain)) ...[
        Tip(icon: LucideIcons.pencil, label: 'Reschedule or change panel', size: 16, onPressed: busy ? null : onEdit),
        if (!soon || i.i('starts') < now) ...[
          Tip(icon: LucideIcons.check, label: 'Mark held', size: 16, onPressed: busy ? null : () => onStatus(1, 'Marked held')),
          Tip(icon: LucideIcons.eyeOff, label: 'Mark no-show', size: 16, onPressed: busy ? null : () => onStatus(2, 'Marked no-show')),
        ],
      ],
      if (open && session.can('interviews', 'cancel', chain))
        Tip(icon: LucideIcons.x, label: 'Cancel interview', danger: true, size: 16, onPressed: busy ? null : onCancel),
    ];
    return Opacity(
      opacity: status == 3 ? 0.7 : 1,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        decoration: BoxDecoration(
          color: Ex.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Ex.line2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  RowIcon(LucideIcons.calendar, tone: status == 0 ? Tone.info : (status == 1 ? Tone.ok : (status == 2 ? Tone.bad : Tone.off)), size: 36),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(interviewKind[i.i('kind')] ?? 'Interview', style: Ex.text(size: 15, weight: FontWeight.w600)),
                        Text('${dateTime(i.n('starts'))} · ${n(i.i('minutes'))} min${status == 0 ? ' · ${ago(i.n('starts'))}' : ''}', style: Ex.mutedSmall),
                      ],
                    ),
                  ),
                  if (isWide(context)) ...[
                    const SizedBox(width: 10),
                    StatusChip(label(interviewStatus, status)),
                    if (actions.isNotEmpty) ...[const SizedBox(width: 10), Wrap(spacing: 6, runSpacing: 6, children: actions)],
                  ],
                ],
              ),
            ),
            // As the web on a phone: the status wraps under the title and the buttons take a line of their
            // own, on the right.
            if (!isWide(context)) ...[
              Align(alignment: Alignment.centerLeft, child: StatusChip(label(interviewStatus, status))),
              if (actions.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 8),
                  child: Align(alignment: Alignment.centerRight, child: TipGroup(tips: actions, spacing: 6)),
                )
              else
                const SizedBox(height: 10),
            ],
            Container(
              padding: const EdgeInsets.only(top: 10),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Ex.line2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Panel · ${n(submitted)} of ${n(panel.length)} scorecards in',
                    style: Ex.text(size: 12.5, weight: FontWeight.w600, color: Ex.muted),
                  ),
                  for (final p in panel) _PanelMember(p: p, me: p.str('staff') == me),
                  if (mine != null && !done && session.can('interviews', 'score', chain) && status != 3)
                    if (_scoring)
                      ScorecardForm(
                        interview: i.str('id'),
                        card: mine,
                        onCancel: () => setState(() => _scoring = false),
                        onDone: (r) {
                          setState(() => _scoring = false);
                          widget.onScored(r);
                        },
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: mine.i('submitted') > 0
                              ? OutlinedButton.icon(
                                  onPressed: () => setState(() => _scoring = true),
                                  style: _smallButton,
                                  icon: const Icon(LucideIcons.star, size: 15),
                                  label: const Text('Edit my scorecard'),
                                )
                              : FilledButton.icon(
                                  onPressed: () => setState(() => _scoring = true),
                                  style: _smallButton,
                                  icon: const Icon(LucideIcons.star, size: 15),
                                  label: const Text('Fill my scorecard'),
                                ),
                        ),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const criteria = [('knowledge', 'Subject knowledge', 'Knowledge'), ('pedagogy', 'Pedagogy', 'Pedagogy'), ('communication', 'Communication', 'Communication')];

class _PanelMember extends StatelessWidget {
  const _PanelMember({required this.p, required this.me});
  final Json p;
  final bool me;
  @override
  Widget build(BuildContext context) {
    final scores = p.obj('scores');
    final submitted = p.i('submitted') > 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PersonAvatar(name: p.str('staff_name'), id: p.s('staff'), photo: p.n('staff_photo'), size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(me ? 'You' : p.str('staff_name'), style: Ex.text(size: 13.5, weight: FontWeight.w600)),
                if (!submitted)
                  Text('Not submitted yet', style: Ex.mutedSmall)
                else ...[
                  Wrap(
                    spacing: 12,
                    children: [
                      for (final c in criteria)
                        Tooltip(
                          message: c.$2,
                          child: Text.rich(
                            TextSpan(
                              style: Ex.text(size: 13),
                              children: [
                                TextSpan(text: '${c.$3} '),
                                TextSpan(
                                  text: '${scores?.n(c.$1) ?? '—'}',
                                  style: Ex.text(size: 13, weight: FontWeight.w700),
                                ),
                                const TextSpan(text: '/5'),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (p.s('notes') != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(p.str('notes'), style: Ex.text(size: 13, color: Ex.ink2)),
                    ),
                ],
              ],
            ),
          ),
          if (submitted && p.n('verdict') != null) StatusChip(label(verdictName, p.n('verdict'))),
        ],
      ),
    );
  }
}

/// The web's `.btn.sm`.
final _smallButton = ButtonStyle(
  minimumSize: const WidgetStatePropertyAll(Size(0, 32)),
  padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 14)),
  textStyle: WidgetStatePropertyAll(Ex.text(size: 13.5, weight: FontWeight.w600)),
);

/// The caller's own scorecard, inside the interview card (as the web's `.hire-scorecard`).
class ScorecardForm extends StatefulWidget {
  const ScorecardForm({super.key, required this.interview, required this.card, required this.onCancel, required this.onDone});
  final String interview;
  final Json card;
  final VoidCallback onCancel;

  /// Saved: the application as it is now.
  final ValueChanged<Json> onDone;
  @override
  State<ScorecardForm> createState() => _ScorecardFormState();
}

class _ScorecardFormState extends State<ScorecardForm> with SheetForm {
  late final Map<String, int> _scores = {
    for (final c in criteria)
      if (widget.card.obj('scores')?.n(c.$1) != null) c.$1: widget.card.obj('scores')!.i(c.$1),
  };
  late int? _verdict = widget.card.n('verdict');
  late final _notes = TextEditingController(text: widget.card.s('notes') ?? '');

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (criteria.any((c) => (_scores[c.$1] ?? 0) == 0)) return fail('Score each of the three from 1 to 5');
    if (_verdict == null) return fail('Pick a verdict');
    await run(() async {
      final notes = _notes.text.trim();
      final r = await api.scorecard(widget.interview, scores: _scores, verdict: _verdict!, notes: notes.isEmpty ? null : notes);
      if (mounted) widget.onDone(r);
    });
  }

  Widget _rate(String legend, Widget dots) {
    final wide = isWide(context);
    final label = Text(legend, style: Ex.text(size: 14, weight: FontWeight.w600));
    if (!wide) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [label, const SizedBox(height: 6), dots]);
    }
    return Row(children: [SizedBox(width: 150, child: label), const SizedBox(width: 12), Expanded(child: dots)]);
  }

  Widget _dots<T>(T? value, List<(T, String, Tone)> options, ValueChanged<T> onChanged) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final (v, text, tone) in options)
        _Dot(
          text: text,
          on: v == value,
          fill: tone == Tone.ok ? Ex.tealInk : (tone == Tone.bad ? Ex.redInk : Ex.ink),
          onTap: busy ? null : () => onChanged(v),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 4),
    padding: const EdgeInsets.only(top: 12),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: Ex.line3)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final c in criteria) ...[
          _rate(c.$2, _dots<int>(_scores[c.$1], [for (final v in [1, 2, 3, 4, 5]) (v, '$v', Tone.info)], (v) => setState(() => _scores[c.$1] = v))),
          const SizedBox(height: 12),
        ],
        _rate('Verdict', _dots<int>(_verdict, [for (final v in [0, 1, 2, 3]) (v, verdictName[v]!.$1, verdictName[v]!.$2)], (v) => setState(() => _verdict = v))),
        const SizedBox(height: 12),
        const FieldLabel('Notes', optional: true),
        TextField(
          controller: _notes,
          maxLength: 4000,
          minLines: 3,
          maxLines: 6,
          decoration: const InputDecoration(hintText: 'What stood out, for the rest of the panel.', counterText: ''),
        ),
        if (error != null) ...[const SizedBox(height: 12), ErrorBox(error!)],
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton(onPressed: busy ? null : widget.onCancel, style: _smallButton, child: const Text('Cancel')),
            FilledButton(onPressed: busy ? null : _submit, style: _smallButton, child: Text(busy ? 'Saving…' : 'Submit scorecard')),
          ],
        ),
      ],
    ),
  );
}

/// One choice of a scorecard row: a pill that fills when picked (teal for yes, red for no).
class _Dot extends StatelessWidget {
  const _Dot({required this.text, required this.on, required this.fill, required this.onTap});
  final String text;
  final bool on;
  final Color fill;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: on,
    child: Material(
      color: on ? fill : Ex.white,
      shape: StadiumBorder(side: BorderSide(color: on ? fill : Ex.line3)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        hoverColor: on ? null : Ex.paper3,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minWidth: 38),
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Center(
            widthFactor: 1,
            child: Text(text, style: Ex.text(size: 14, weight: FontWeight.w600, color: on ? Ex.white : Ex.ink)),
          ),
        ),
      ),
    ),
  );
}

/// Schedules an interview, or reschedules one and changes its panel. Pops with (application, toast text).
class InterviewForm extends StatefulWidget {
  const InterviewForm({super.key, required this.app, this.interview});
  final Json app;
  final Json? interview;
  @override
  State<InterviewForm> createState() => _InterviewFormState();
}

class _InterviewFormState extends State<InterviewForm> with SheetForm {
  late final Json? iv = widget.interview;
  late final String? me = myId(session.account);
  late int _kind = iv?.i('kind') ?? (widget.app.list('interviews').isNotEmpty ? 1 : 0);
  late int? _starts = iv?.n('starts') ?? _tomorrowAtTen();
  late final _minutes = TextEditingController(text: '${iv?.i('minutes') ?? 30}');
  late final _link = TextEditingController(text: iv?.s('link') ?? '');
  late final Set<String> _panel = iv != null ? {for (final p in iv!.list('panel')) p.str('staff')} : {?me};
  String _q = '';

  static int _tomorrowAtTen() {
    final t = DateTime.now().add(const Duration(days: 1));
    return DateTime(t.year, t.month, t.day, 10).millisecondsSinceEpoch;
  }

  @override
  void dispose() {
    _minutes.dispose();
    _link.dispose();
    super.dispose();
  }

  /// Staff who can sit on the panel: everyone current when the caller may list staff, else the caller and the panel so far.
  List<({String id, String name, String title, int? photo})> get _people {
    final list = [
      for (final s in session.staffList.value.where((s) => s.i('status') < 3))
        (id: s.str('id'), name: s.str('name'), title: s.str('title'), photo: s.n('photo')),
    ];
    final known = {for (final s in list) s.id};
    for (final p in iv?.list('panel') ?? const <Json>[]) {
      if (!known.contains(p.str('staff'))) list.add((id: p.str('staff'), name: p.str('staff_name'), title: '', photo: p.n('staff_photo')));
    }
    final acc = session.account;
    if (me != null && !list.any((s) => s.id == me)) {
      list.insert(0, (id: me!, name: acc?.str('name') ?? 'You', title: acc?.obj('staff')?.str('title') ?? '', photo: acc?.n('photo')));
    }
    return list..sort((a, b) => a.id == me ? -1 : (b.id == me ? 1 : a.name.compareTo(b.name)));
  }

  Future<void> _submit() async {
    final at = _starts;
    final mins = int.tryParse(_minutes.text.trim());
    final link = _link.text.trim();
    final now = DateTime.now().millisecondsSinceEpoch;
    if (at == null) return fail('Pick when it starts');
    if (iv == null && at < now - 5 * 60000) return fail('Pick a time in the future');
    if (mins == null || mins < 5 || mins > 480) return fail('Length is 5 to 480 minutes');
    if (!link.startsWith('https://')) return fail('The meeting link must start with https://');
    if (_panel.isEmpty) return fail('Pick at least one person for the panel');
    await run(() async {
      final iv = this.iv;
      (Json, String)? out;
      if (iv != null) {
        final b = <String, Object?>{};
        if (at != iv.i('starts')) b['starts'] = at;
        if (mins != iv.i('minutes')) b['minutes'] = mins;
        if (link != iv.str('link')) b['link'] = link;
        final before = (iv.list('panel').map((p) => p.str('staff')).toList()..sort()).join(',');
        final after = (_panel.toList()..sort()).join(',');
        if (before != after) b['panel'] = _panel.toList();
        if (b.isNotEmpty) out = (await api.updateInterview(iv.str('id'), b), 'Interview updated');
      } else {
        out = (
          await api.scheduleInterview(widget.app.str('id'), {'kind': _kind, 'starts': at, 'minutes': mins, 'link': link, 'panel': _panel.toList()}),
          'Interview scheduled',
        );
      }
      if (mounted) Navigator.of(context).pop(out);
    });
  }

  @override
  Widget build(BuildContext context) {
    final iv = this.iv;
    final people = _people;
    final t = _q.trim().toLowerCase();
    final shown = people.where((p) => t.isEmpty || _panel.contains(p.id) || p.name.toLowerCase().contains(t) || p.title.toLowerCase().contains(t)).toList();
    final name = widget.app.str('user_name');
    return FormFrame(
      title: iv != null ? 'Reschedule interview' : 'Schedule an interview',
      intro: iv != null
          ? '${interviewKind[iv.i('kind')]} with $name. Changing the panel keeps the scorecards already submitted.'
          : 'With $name. They see the time and link in the app. Each panel member fills a scorecard.',
      error: error,
      busy: busy,
      submit: iv != null ? 'Save' : 'Schedule',
      onSubmit: _submit,
      children: [
        if (iv == null)
          SelectBox<int>(
            label: 'Kind',
            value: _kind,
            options: [
              for (final k in [0, 1, 2, 3]) (k, interviewKind[k]!),
            ],
            onChanged: (k) => setState(() => _kind = k),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: FieldInput(
                spec: const FieldSpec('starts', 'Starts', type: FieldType.dateTime, required: true),
                value: _starts,
                onChanged: (v) => setState(() => _starts = v as int?),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const FieldLabel('Minutes'),
                  TextField(controller: _minutes, keyboardType: TextInputType.number),
                ],
              ),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const FieldLabel('Meeting link'),
            TextField(
              controller: _link,
              maxLength: 500,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(hintText: 'https://meet.google.com/…', counterText: ''),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: 'Panel'),
                    TextSpan(text: ' · ${n(_panel.length)} picked', style: Ex.text(size: 14, color: Ex.muted)),
                  ],
                ),
                style: Ex.text(size: 14, weight: FontWeight.w600),
              ),
            ),
            if (people.length > 6)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: TextField(onChanged: (v) => setState(() => _q = v), decoration: const InputDecoration(hintText: 'Find staff by name or title')),
              ),
            // As the web's .hire-people: a bordered box of compact rows that scrolls past 220px.
            Container(
              constraints: const BoxConstraints(maxHeight: 220),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Ex.white,
                border: Border.all(color: Ex.line),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final p in shown)
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      hoverColor: Ex.paper3,
                      onTap: () => setState(() => _panel.contains(p.id) ? _panel.remove(p.id) : _panel.add(p.id)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: Checkbox(
                                value: _panel.contains(p.id),
                                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                visualDensity: VisualDensity.compact,
                                onChanged: (on) => setState(() => on == true ? _panel.add(p.id) : _panel.remove(p.id)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            PersonAvatar(name: p.name, id: p.id, photo: p.photo, size: 24),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(text: p.id == me ? '${p.name} (you)' : p.name),
                                    if (p.title.isNotEmpty) TextSpan(text: ' · ${p.title}', style: Ex.text(size: 13, color: Ex.muted)),
                                  ],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Ex.text(size: 13.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (!session.canAny('staff', 'list')) const Hint('You cannot list staff, so only you can be picked.'),
          ],
        ),
      ],
    );
  }
}
