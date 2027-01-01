// CHECK: the questions of new work as the students will see them, before anything is accepted (and again when they are changed later).
//
// Same for everyone: the questions, each with its answer and rubric, its number, marks, topic and difficulty. Different for each student: the
// list of students (photo, name, marks, how many questions, warnings); a tap opens one student's questions, with next and previous. Icon
// buttons swap a question, swap all, keep a question so "swap all" leaves it, undo the last swap, show or hide the rubric and report a mistake.
// Accept accepts one paper or all of them. Leaving keeps the draft. Nothing is printed, saved or downloaded here.

import 'package:eduxal_core/content.dart';
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../content/compose.dart' show ContentMissing;
import '../content/pins.dart';
import '../content/store.dart';
import '../data/ids.dart';
import '../screens/classes_data.dart';
import '../screens/classes_ui.dart';
import '../ui/kit.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';
import 'draft.dart';
import 'papers_preview.dart';
import 'question_news.dart';
import 'question_tools.dart';
import 'widgets.dart';

class CheckPage extends StatefulWidget {
  const CheckPage({super.key, required this.item, this.then, this.changing = false, this.readOnly = false, this.settings, this.student});
  final String item;

  /// Opens this page after Accept has accepted everything (the work page, when the flow that made the draft is done).
  final void Function(BuildContext context)? then;

  /// The questions are accepted already and are being changed: papers in students' hands will not match the new ones.
  final bool changing;

  /// Only reading: the questions with their rubric, nothing can be changed (the work page's Questions).
  final bool readOnly;
  final DraftSettings? settings;

  /// Open one student's questions at once.
  final String? student;
  @override
  State<CheckPage> createState() => _CheckPageState();
}

class _CheckPageState extends State<CheckPage> {
  Draft? _draft;
  Work? _opened;
  Work? get _work => _draft?.work ?? _opened;

  /// Only reading: asked for, or this person may not change the questions.
  bool _ro = true;
  bool _mayAccept = false;
  WorkSpec? _spec;
  late String? _student = widget.student;
  bool _rubric = true;
  bool _warned = false;
  bool _loaded = false;
  bool _changed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final s = School.of(context);
    final w = _opened = workById(s.db, s.access, widget.item);
    _spec = w == null ? null : workSpec(s, widget.item);
    if (w != null && _spec != null) {
      final rights = WorkRights(s.access, w);
      _ro = widget.readOnly || !rights.questions;
      _mayAccept = rights.accept && !widget.readOnly;
      _draft = Draft(s, w, _spec!, settings: widget.settings, readOnly: _ro)..load();
    }
  }

  @override
  void dispose() {
    _draft?.dispose();
    super.dispose();
  }

  bool get _changing => widget.changing || (_work != null && !_work!.draft);

  /// The questions as they are shown must still be the school's: a colleague may have changed them while this page was open.
  Future<bool> _fresh(Iterable<String> keys) async {
    if (await _draft!.fresh(keys)) return true;
    toast('These questions were changed meanwhile. They are shown as they are now.', bad: true);
    return false;
  }

  /// Before anything changes: the papers are as they are shown, and for questions that were accepted, the papers already printed will not
  /// match, and pages scanned stop it.
  Future<bool> _gate(String key) async {
    if (_draft!.busy || !await _fresh([key]) || !mounted) return false;
    if (!_changing) return true;
    final s = School.of(context);
    final d = _draft!;
    final scanned = d.same ? s.db.count('SELECT count(*) FROM sheets WHERE item = ?', [bytesOf(widget.item)]) > 0 : s.db.count('SELECT count(*) FROM sheets WHERE item = ? AND student = ?', [bytesOf(widget.item), bytesOf(key)]) > 0;
    if (scanned) {
      toast(d.same ? 'Pages of this work are scanned already, so its questions cannot be changed.' : 'A page of this paper is scanned already, so its questions cannot be changed.', bad: true);
      return false;
    }
    if (_warned) return true;
    final ok = await confirm(
      context,
      title: 'Change accepted questions?',
      body: 'Papers already printed will no longer match. Print the changed papers again, and give those out instead. Old pages scanned later are never marked against the new questions.',
      yes: 'Change',
      no: 'Keep',
    );
    if (ok) _warned = true;
    return ok;
  }

  Future<void> _swap(DraftPaper p, int i) async {
    if (!await _gate(p.key)) return;
    final why = await _draft!.swap(p.key, i);
    _changed = true;
    if (why != null && mounted) toast(why, bad: true);
  }

  Future<void> _swapAll(DraftPaper p) async {
    if (!await _gate(p.key)) return;
    final say = await _draft!.swapAll(p.key);
    _changed = true;
    if (mounted && say.isNotEmpty) toast(say);
  }

  Future<void> _swapEverything() async {
    final d = _draft!;
    for (final p in d.papers) {
      if (!await _gate(p.key)) return;
      if (d.same) break;
    }
    final say = await d.swapEverything();
    _changed = true;
    if (mounted && say.isNotEmpty) toast(say);
  }

  Future<void> _lock(DraftPaper p, int i) async {
    if (!await _gate(p.key)) return;
    _draft!.toggleLock(p.key, i);
    _changed = true;
  }

  Future<void> _undo() async {
    for (final k in _draft!.undoKeys) {
      if (!await _gate(k)) return;
    }
    if (!await _draft!.undo()) {
      toast('Nothing to undo.');
    } else {
      _changed = true;
      toast('The last swap is undone.');
    }
  }

  Future<void> _report(DraftEntry e) async {
    final s = School.of(context);
    var reason = 0;
    final body = TextEditingController();
    const reasons = ['A wrong answer', 'It is unclear', 'A typing mistake', 'Wrong level', 'The marking points', 'Something else'];
    final sent = await openSheet<bool>(
      context,
      title: 'Report a mistake',
      builder: (c) => StatefulBuilder(
        builder: (c, set) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('This goes to the people who write the questions. Nothing about students is sent.', style: Ex.text(size: 13.5, color: kMuted, height: 1.45)),
            const SizedBox(height: 12),
            for (final (i, r) in reasons.indexed) OptionTile(title: r, on: reason == i, onTap: () => set(() => reason = i)),
            const SizedBox(height: 4),
            ExTextField(
              controller: body,
              minLines: 2,
              maxLines: 5,
              maxLength: 1000,
              decoration: const InputDecoration(labelText: 'What is wrong'),
            ),
          ],
        ),
      ),
      action: 'Send',
      onAction: (c) async {
        if (body.text.trim().isEmpty) {
          toast('Say what is wrong.', bad: true);
          return null;
        }
        return true;
      },
    );
    final text = body.text.trim();
    body.dispose();
    if (sent != true || !mounted) return;
    final why = _draft!.report(e, reason: reason, body: text);
    if (why != null) return toast(why, bad: true);
    done('Sent. Thank you.', offline: !s.sync.online);
  }

  Future<void> _accept({Set<String>? only}) async {
    final d = _draft!;
    final s = School.of(context);
    if (d.busy || !await _fresh(only ?? {for (final p in d.papers) p.key}) || !mounted) return;
    final who = only == null ? d.papers : d.papers.where((p) => only.contains(p.key)).toList();
    final warned = who.where((p) => p.warnings.isNotEmpty).length;
    if (warned > 0) {
      final ok = await confirm(
        context,
        title: 'Accept with warnings?',
        body: d.same ? 'The questions have warnings (shown at the top). Accept them as they are?' : '${plural(warned, 'paper')} ${warned == 1 ? 'has' : 'have'} warnings. Accept ${warned == 1 ? 'it' : 'them'} as ${warned == 1 ? 'it is' : 'they are'}?',
        yes: 'Accept',
        no: 'Look again',
      );
      if (!ok || !mounted) return;
    }
    if (who.any((p) => p.entries.isEmpty)) {
      toast('There are no questions to accept. Swap in some, or wait for the curriculum to have questions for this.', bad: true);
      return;
    }
    d.accept(only: only);
    if (!mounted) return;
    final all = d.same || d.papers.every((p) => p.accepted);
    if (all) {
      done('${_work!.title} is ready. Print the papers when you need them.', offline: !s.sync.online);
      if (widget.then != null) {
        widget.then!(context);
      } else {
        Navigator.of(context).pop();
      }
    } else {
      done('Accepted.', offline: !s.sync.online);
      setState(() => _student = null);
    }
  }

  /// Leaving: the draft stays, and the work shows as Draft until it is accepted; changed accepted questions say a reprint is due.
  Future<void> _leave() async {
    final nav = Navigator.of(context);
    final s = School.of(context);
    if (_changing && _changed) {
      final print = await confirm(context, title: 'Print the changed papers?', body: 'Papers in students\' hands no longer match. Choose what to print when you are ready.', yes: 'Print', no: 'Later');
      if (print && mounted) {
        final spec = workSpec(s, widget.item);
        if (spec != null && mounted) await openPapers(context, s, spec);
      }
    } else if (_work!.draft && !_ro) {
      toast('Saved as a draft. Open the work to go on.');
    }
    if (mounted) nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final w = _work, d = _draft;
    if (w == null || _spec == null || d == null) {
      return const DrillPage(title: 'Check', children: [SizedBox(height: 16), Note('These questions cannot be shown here. They are not on this device, or you may not open them.', tint: Tint.muted)]);
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_student != null && !d.same) {
          setState(() => _student = null);
        } else {
          _leave();
        }
      },
      child: ListenableBuilder(
        listenable: d,
        builder: (context, _) {
          if (d.loading) return DrillPage(title: 'Check', subtitle: '${w.title} · ${w.streamName}', children: const [Padding(padding: EdgeInsets.all(40), child: Center(child: ExSpinner()))]);
          if (d.error != null) {
            return DrillPage(
              title: 'Check',
              subtitle: '${w.title} · ${w.streamName}',
              children: [
                const SizedBox(height: 16),
                Note(d.error is ContentMissing ? notOnDevice : 'The questions could not be shown: ${d.error}', tint: Tint.amber, key: const Key('questionsMissing')),
              ],
            );
          }
          final one = d.same ? d.papers.firstOrNull : (_student == null ? null : d.paper(_student!));
          final ro = _ro;
          final tools = <Widget>[
            if (!ro) ...[
              IconBtn(icon: LucideIcons.shuffle, label: _student == null && !d.same ? 'Swap all papers' : 'Swap all', onPressed: d.busy ? null : () => one == null ? _swapEverything() : _swapAll(one)),
              const SizedBox(width: 6),
              IconBtn(icon: LucideIcons.undo2, label: 'Undo swap', onPressed: d.canUndo && !d.busy ? _undo : null),
              const SizedBox(width: 6),
            ],
            if (one != null) IconBtn(icon: _rubric ? LucideIcons.eyeOff : LucideIcons.eye, label: _rubric ? 'Hide answers' : 'Show answers', onPressed: () => setState(() => _rubric = !_rubric)),
          ];
          final title = d.same ? 'Check' : (one?.name ?? 'Check');
          final sub = d.same ? '${w.title} · ${w.streamName} · same for everyone' : (one == null ? '${w.title} · ${w.streamName} · different for each student' : '${w.title} · ${one.number.isEmpty ? '' : 'Adm ${one.number} · '}${one.entries.length} questions · ${one.marks} marks');
          final settled = _changing || !_mayAccept;
          return DrillPage(
            title: title, named: true,
            subtitle: sub,
            actions: [...tools, const SizedBox(width: 8)],
            action: settled ? null : (d.same ? 'Accept' : (one == null ? 'Accept all' : null)),
            onAction: () => _accept(),
            nav: one != null && !d.same ? _StudentNav(draft: d, current: one, changing: settled, onGo: (k) => setState(() => _student = k), onAccept: () => _accept(only: {one.key})) : null,
            children: [
              if (_changing && !ro) const Padding(padding: EdgeInsets.only(top: 12), child: Note('These questions are accepted. A change means the papers already printed no longer match.', tint: Tint.amber)),
              NewsBanner(item: widget.item),
              for (final g in d.general) Padding(padding: const EdgeInsets.only(top: 12), child: Note(g, tint: Tint.amber)),
              if (d.same && one != null) ...[
                for (final x in one.warnings) Padding(padding: const EdgeInsets.only(top: 12), child: Note(x, tint: Tint.amber)),
                const SizedBox(height: 12),
                _paper(s, one),
              ] else if (one != null) ...[
                for (final x in one.warnings) Padding(padding: const EdgeInsets.only(top: 12), child: Note(x, tint: Tint.amber)),
                const SizedBox(height: 12),
                _paper(s, one),
              ] else
                _students(d),
            ],
          );
        },
      ),
    );
  }

  Widget _students(Draft d) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Group(
      title: 'Students · ${d.papers.length}',
      empty: 'There are no students in this class yet.',
      children: [
        for (final p in d.papers)
          Item(
            key: Key('check-${p.key}'),
            icon: Icons.person_outline,
            leading: PersonPhoto(kind: PersonKind.student, id: p.key, name: p.name, size: 38),
            title: p.name,
            meta: '${p.number.isEmpty ? '' : 'Adm ${p.number} · '}${plural(p.entries.length, 'question')} · ${p.marks} marks',
            right: p.accepted ? 'Accepted' : null,
            rightTint: Tint.teal,
            footer: p.warnings.isEmpty
                ? null
                : Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Wrap(spacing: 6, runSpacing: 4, children: [for (final x in p.warnings) Pill(x, tint: Tint.amber)]),
                  ),
            onTap: () => setState(() => _student = p.key),
          ),
      ],
    ),
  );

  Widget _paper(SchoolCtx s, DraftPaper p) {
    final store = contentStoreFor(s.id);
    final may = s.access.anywhere('comments', 'send');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (p.entries.isEmpty) const Note('There are no questions here yet. Swap in some, or wait for the curriculum to have published questions for this.', tint: Tint.muted),
        for (final (i, e) in p.entries.indexed)
          Container(
            key: Key('question-${i + 1}'),
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.locked.contains(e.id) ? Ex.ink : const Color(0xFFE3E6EE), width: p.locked.contains(e.id) ? 1.5 : 1)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (e.meta != null) Pill(difficultyWords(e.difficulty)),
                            if (_topicName(s, e) != null) Pill(_topicName(s, e)!, tint: Tint.muted),
                            if (e.unreviewed) const Pill('Not reviewed', tint: Tint.amber),
                            if (p.locked.contains(e.id)) const Pill('Kept', tint: Tint.teal),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (!_ro) ...[
                      IconBtn(icon: LucideIcons.shuffle, label: 'Swap', hint: 'Swap question ${i + 1}', onPressed: _draft!.busy ? null : () => _swap(p, i)),
                      const SizedBox(width: 6),
                      IconBtn(icon: p.locked.contains(e.id) ? LucideIcons.lock : LucideIcons.lockOpen, label: p.locked.contains(e.id) ? 'Unlock' : 'Keep', hint: p.locked.contains(e.id) ? 'Unlock question ${i + 1}' : 'Keep question ${i + 1}', on: p.locked.contains(e.id), onPressed: _draft!.busy ? null : () => _lock(p, i)),
                    ],
                    if (may && !e.missing) ...[if (!_ro) const SizedBox(width: 6), IconBtn(icon: LucideIcons.flag, label: 'Report', hint: 'Report a mistake in question ${i + 1}', onPressed: () => _report(e))],
                    if (!e.missing) ...[const SizedBox(width: 6), QuestionTools(question: e.id, lesson: e.pin.lesson ?? e.meta?.lesson, version: e.pin.version, published: e.meta, item: widget.item, report: false, onSaved: () => _draft?.load())],
                  ],
                ),
                const SizedBox(height: 10),
                if (e.q == null) const Note('This question is not on this device yet. Connect to the internet once and open this again.', tint: Tint.amber) else QuestionView(q: e.q!, lesson: e.pin.lesson, load: store.media, number: i + 1, answers: _rubric, spaces: false),
              ],
            ),
          ),
      ],
    );
  }

  String? _topicName(SchoolCtx s, DraftEntry e) {
    final t = _draft?.pools.topicOfLesson(e.pin.lesson ?? e.meta?.lesson);
    return t == null ? null : s.db.value('SELECT name FROM topics WHERE id = ?', [bytesOf(t)]) as String?;
  }
}

/// Under a student's questions: previous and next student, and Accept for this one.
class _StudentNav extends StatelessWidget {
  const _StudentNav({required this.draft, required this.current, required this.changing, required this.onGo, required this.onAccept});
  final Draft draft;
  final DraftPaper current;
  final bool changing;
  final void Function(String key) onGo;
  final VoidCallback onAccept;
  @override
  Widget build(BuildContext context) {
    final i = draft.papers.indexOf(current);
    final prev = i > 0 ? draft.papers[i - 1] : null, next = i >= 0 && i < draft.papers.length - 1 ? draft.papers[i + 1] : null;
    return Row(
      children: [
        IconBtn(icon: LucideIcons.chevronLeft, label: 'Previous student', onPressed: prev == null ? null : () => onGo(prev.key)),
        const SizedBox(width: 8),
        IconBtn(icon: LucideIcons.chevronRight, label: 'Next student', onPressed: next == null ? null : () => onGo(next.key)),
        const SizedBox(width: 12),
        Expanded(
          child: changing
              ? const SizedBox.shrink()
              : FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  onPressed: current.accepted ? null : onAccept,
                  child: Text(current.accepted ? 'Accepted' : 'Accept'),
                ),
        ),
      ],
    );
  }
}
