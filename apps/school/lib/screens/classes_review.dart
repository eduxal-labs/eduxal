// AI mark review: the answers the AI was unsure about (answers.unsure), one at a time, with the
// answer cut from the scan, why the AI was unsure, the marking scheme with what it found, and a
// stepper to change the mark before confirming. Confirming is answers.mark, changed or not: the mark is
// then the teacher's, and the school adds up the result. Each confirm is its own action, so leaving
// keeps what was confirmed. With a student it shows that student's whole paper, sure marks too. Phone:
// one answer per screen, confirm at the bottom. Desktop: three panes (list of answers, scanned answer,
// mark and scheme), Enter confirms and − / + change the mark.

import 'package:eduxal_core/content.dart';
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../content/store.dart';
import '../data/answers.dart';
import '../data/db.dart' show Rec;
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/photo.dart' show ScanView, scanBytes;
import '../ui/scope.dart';
import 'classes_data.dart';
import 'classes_ui.dart';
import '../work/question_tools.dart';

class _Answer {
  _Answer(Rec r)
    : student = hexOf(r['student']),
      name = (r['name'] as String?) ?? 'Student',
      question = hexOf(r['question']),
      version = r['version'] == null ? null : hexOf(r['version']),
      lesson = r['lesson'] == null ? null : hexOf(r['lesson']),
      score = (r['score'] as int?) ?? 0,
      max = (r['marks'] as int?) ?? 0,
      unsure = r['unsure'] as int?,
      manner = r['manner'] as int?,
      byTeacher = r['marker'] != 0,
      cuts = cutsOf(r),
      points = pointsOf(r);
  final String student;
  final String name;
  final String question;
  final String? version;
  final String? lesson;

  /// The mark now, out of [max].
  final int score;
  final int max;
  final int? unsure;
  final int? manner;
  final bool byTeacher;
  final List<String> cuts;
  final List<int> points;
}

class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key, required this.item, this.student});
  final String item;

  /// Show all of this student's answers instead of everyone's unsure ones.
  final String? student;
  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  bool _loaded = false;
  String _title = 'Work';
  String _stream = '';
  List<_Answer> _list = [];
  final Map<int, int> _scores = {};
  final Set<int> _done = {};
  int _i = 0;
  final _focus = FocusNode();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final s = School.of(context);
    final db = s.db;
    final id = bytesOf(widget.item);
    final w = workById(db, s.access, widget.item);
    final head = db.first('SELECT title, allocation FROM assessments WHERE id = ? UNION ALL SELECT title, allocation FROM homeworks WHERE id = ?', [id, id]);
    _title = w?.title ?? (head?['title'] as String?) ?? 'Work';
    final alloc = head?['allocation'];
    _stream = w?.streamName ?? (alloc == null ? '' : streamName(db, hexOf(db.value('SELECT stream FROM allocations WHERE id = ?', [alloc]))));
    final who = widget.student;
    _list = [for (final r in answerRows(db, widget.item, student: who == null ? null : bytesOf(who), unsure: who == null)) _Answer(r)];
    // answers that need nothing count as confirmed
    for (final (i, x) in _list.indexed) {
      if (x.unsure == null) _done.add(i);
    }
    final first = _list.indexWhere((x) => x.unsure != null);
    if (first > 0) _i = first;
    _fetch();
  }

  /// The question of the answer on screen, from the copy on this device when offline.
  Future<Question?> _question(_Answer a) => _questions.putIfAbsent(a.question, () async {
    if (a.version == null) return null;
    try {
      return await _store.question(a.question, a.version!);
    } catch (_) {
      _questions.remove(a.question);
      return null;
    }
  });
  final _questions = <String, Future<Question?>>{};
  late final _store = ContentStore(School.of(context).id);

  /// Gets the next pictures early, so moving on does not wait for them.
  void _fetch() {
    final school = School.of(context).id;
    for (final a in _list.skip(_i).take(4)) {
      for (final c in a.cuts) {
        scanBytes(school, c);
      }
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  _Answer get _cur => _list[_i];
  int _score(int i) => _scores[i] ?? _list[i].score;

  /// Nothing left to do for this answer: a changed mark can still be confirmed.
  bool _settled(int i) => _done.contains(i) && !_scores.containsKey(i);
  int get _left => _list.length - _done.length;
  String get _heading => widget.student == null ? 'Review AI marks' : _list.firstOrNull?.name ?? 'Paper';

  void _bump(int d) {
    if (_list.isEmpty) return;
    setState(() => _scores[_i] = (_score(_i) + d).clamp(0, _cur.max));
  }

  void _accept() {
    if (_list.isEmpty || _settled(_i)) return;
    final s = School.of(context);
    final a = _cur;
    final score = _score(_i);
    final key = {'student': bytesOf(a.student), 'item': bytesOf(widget.item), 'question': bytesOf(a.question)};
    s.sync.act(
      'answers',
      'mark',
      AnswersMark(student: bytesOf(a.student), item: bytesOf(widget.item), question: bytesOf(a.question), score: Int64(score), marks: Int64(a.max)),
      what: score == a.score ? 'Confirmed the AI mark for ${a.name} in $_title' : 'Changed ${a.name}\'s mark in $_title to $score of ${a.max}',
      local: (l) => patch(l, s.db, 'answers', key, {'score': score, 'unsure': null, 'marker': 1, 'updated': DateTime.now().millisecondsSinceEpoch}),
    );
    final was = _left;
    setState(() {
      _list[_i] = _Answer({...s.db.first('SELECT * FROM answers WHERE student = ? AND item = ? AND question = ?', key.values.toList())!, 'name': a.name});
      _scores.remove(_i);
      _done.add(_i);
    });
    if (_left == 0 && was > 0) {
      done(widget.student == null ? 'All ${plural(_list.length, 'mark')} confirmed. $_title is ready to release.' : '${a.name}\'s paper is checked.', offline: !s.sync.online);
      Navigator.of(context).pop();
      return;
    }
    for (var k = 1; k <= _list.length; k++) {
      final j = (_i + k) % _list.length;
      if (!_done.contains(j)) {
        setState(() => _i = j);
        _fetch();
        break;
      }
    }
  }

  KeyEventResult _key(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.numpadEnter) {
      _accept();
    } else if (k == LogicalKeyboardKey.minus || k == LogicalKeyboardKey.numpadSubtract) {
      _bump(-1);
    } else if (k == LogicalKeyboardKey.equal || k == LogicalKeyboardKey.add || k == LogicalKeyboardKey.numpadAdd) {
      _bump(1);
    } else if (k == LogicalKeyboardKey.arrowDown && _list.isNotEmpty) {
      setState(() => _i = (_i + 1) % _list.length);
    } else if (k == LogicalKeyboardKey.arrowUp && _list.isNotEmpty) {
      setState(() => _i = (_i - 1 + _list.length) % _list.length);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  String get _acceptLabel => _settled(_i) ? (_cur.byTeacher ? 'Confirmed' : 'Marked') : 'Confirm';
  String _where(int i) =>
      'Question ${1 + [for (final x in _list.take(i))
            if (x.student == _list[i].student) x].length}';

  @override
  Widget build(BuildContext context) => isWide(context) ? _desktop(context) : _phone(context);

  Widget _paper() => _cur.cuts.isEmpty
      ? PaperBox(question: _title, placeholder: 'This answer was marked by hand, so there is no picture of it.')
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, c) in _cur.cuts.indexed)
              Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
                child: ScanView(key: ValueKey(c), scan: c, height: null, title: _cur.name),
              ),
          ],
        );

  Widget _aiBox() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (_cur.unsure != null) ...[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(color: Tint.amber.bg, borderRadius: BorderRadius.circular(12)),
          child: Text(whyUnsure(_cur.unsure), style: Ex.text(size: 14, color: const Color(0xFF6B4100), height: 1.45)),
        ),
        const SizedBox(height: 12),
      ],
      if (lookedLike(_cur.manner) case final looks?) ...[
        ExHint(
          message: 'An estimate from this answer alone. It does not change the mark.',
          child: Row(
            children: [
              const Icon(LucideIcons.redo2, size: 17, color: kMuted),
              const SizedBox(width: 8),
              Expanded(
                child: Text('$looks. The question comes back later.', style: Ex.text(size: 13.5, color: kBody, height: 1.4)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
      if (_cur.version != null) Align(alignment: Alignment.centerRight, child: QuestionTools(question: _cur.question, lesson: _cur.lesson, version: _cur.version!, item: widget.item)),
      FutureBuilder<Question?>(
        key: ValueKey(_cur.question),
        future: _question(_cur),
        builder: (context, snap) {
          final q = snap.data;
          if (q != null) return _scheme(q);
          if (snap.connectionState != ConnectionState.done) return const SizedBox(height: 40);
          return Text('The marking scheme shows here when you are online.', style: Ex.text(size: 13, color: kMuted, height: 1.45));
        },
      ),
    ],
  );

  /// The marking scheme, each point with whether the AI found it in the answer.
  Widget _scheme(Question q) {
    var n = 0;
    final rows = <Widget>[];
    for (final p in q.parts) {
      final answer = p.answer is int && p.options.isNotEmpty ? '${letter(p.answer as int)}: ${p.options[p.answer as int]}' : '${p.answer ?? ''}';
      if (answer.isNotEmpty) {
        rows.add(
          Padding(
            padding: EdgeInsets.only(top: rows.isEmpty ? 0 : 12, bottom: 2),
            child: RichView('${p.label == null ? '' : '(${p.label}) '}**Answer:** $answer', style: Ex.text(size: 14, color: kBody, height: 1.45)),
          ),
        );
      }
      for (final point in p.rubric) {
        final sure = n < _cur.points.length ? _cur.points[n] : null;
        n++;
        final (icon, tint, tip) = switch (sure) {
          null => (Icons.radio_button_unchecked, Tint.muted, ''),
          >= 80 => (Icons.check_circle, Tint.teal, 'Found'),
          <= 20 => (Icons.cancel_outlined, Tint.red, 'Not found'),
          _ => (LucideIcons.circleHelp, Tint.amber, '$sure% sure it is there'),
        };
        rows.add(
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExHint(
                  message: tip,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(icon, size: 19, color: tint.fg),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: RichView('${point.point}${point.accept.isEmpty ? '' : ' · also ${point.accept.join(', ')}'}', style: Ex.text(size: 14, color: kBody, height: 1.4)),
                ),
                const SizedBox(width: 10),
                Text(
                  '${point.marks}',
                  style: Ex.text(size: 14, weight: FontWeight.w700, color: kMuted),
                ),
              ],
            ),
          ),
        );
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
  }

  Widget _stepper() {
    final changed = _score(_i) != _cur.score;
    Widget round(String label, String tip, VoidCallback f) => ExHint(
      message: tip,
      child: SizedBox(
        width: 48,
        height: 48,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            shape: const CircleBorder(),
            padding: EdgeInsets.zero,
            side: const BorderSide(color: Color(0xFFD5D2C8)),
          ),
          onPressed: f,
          child: Text(label, style: Ex.text(size: 24, weight: FontWeight.w500)),
        ),
      ),
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        round('−', 'One mark less', () => _bump(-1)),
        const SizedBox(width: 14),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 86),
          child: Column(
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${_score(_i)} ',
                      style: Ex.heading(size: 30, weight: FontWeight.w800),
                    ),
                    TextSpan(
                      text: '/ ${_cur.max}',
                      style: Ex.heading(size: 18, weight: FontWeight.w600, color: kMuted),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 16,
                child: changed
                    ? Text(
                        'Changed by you',
                        style: Ex.text(size: 12, weight: FontWeight.w600, color: Tint.amber.fg),
                      )
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        round('+', 'One mark more', () => _bump(1)),
      ],
    );
  }

  Widget _empty() => Padding(
    padding: const EdgeInsets.all(16),
    child: Note(
      widget.student == null ? 'Nothing to review in $_title. Every mark the AI was unsure about has been confirmed.' : 'Nothing on this paper is marked yet.',
      tint: widget.student == null ? Tint.teal : Tint.muted,
      icon: Icons.check_circle_outline,
    ),
  );

  // ---------- phone ----------

  Widget _phone(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 62,
        leading: const Center(child: BackSquare(tooltip: 'Back, keeping what you confirmed')),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_heading, style: Ex.heading(size: 16)),
            Text([_title, _stream, if (_left > 0) '$_left left'].where((x) => x.isNotEmpty).join(' · '), style: Ex.text(size: 12.5, color: kMuted)),
          ],
        ),
      ),
      body: _list.isEmpty
          ? _empty()
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                    children: [
                      Row(
                        children: [
                          for (var i = 0; i < _list.length; i++) ...[
                            if (i > 0) const SizedBox(width: 6),
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => setState(() => _i = i),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  child: Container(
                                    height: 4,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(2),
                                      color: i == _i
                                          ? Ex.ink
                                          : _done.contains(i)
                                          ? const Color(0xFF00897B)
                                          : const Color(0xFFD5D2C8),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Expanded(
                            child: Text(widget.student == null ? _cur.name : _where(_i), style: Ex.text(size: 17, weight: FontWeight.w700)),
                          ),
                          Text(
                            '${_i + 1} of ${_list.length}',
                            style: Ex.text(size: 13, weight: FontWeight.w600, color: kMuted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _paper(),
                      const SizedBox(height: 14),
                      _aiBox(),
                      const SizedBox(height: 18),
                      _stepper(),
                    ],
                  ),
                ),
                Container(
                  decoration: const BoxDecoration(
                    color: Ex.white,
                    border: Border(top: BorderSide(color: kCardBorder)),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                  child: SafeArea(
                    top: false,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: _settled(_i) ? null : _accept,
                      child: Text(
                        _acceptLabel,
                        style: Ex.text(size: 17, weight: FontWeight.w700, color: Ex.white),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  // ---------- desktop ----------

  Widget _desktop(BuildContext context) {
    final head = Ex.text(size: 12, weight: FontWeight.w700, color: kMuted).copyWith(letterSpacing: 0.72);
    return Scaffold(
      body: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: _key,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(36, 24, 36, 48),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1240),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ['Classes', if (_stream.isNotEmpty) _stream, _title].join(' / '),
                              style: Ex.text(size: 13, weight: FontWeight.w500, color: kMuted),
                            ),
                            const SizedBox(height: 2),
                            Text(_heading, style: Ex.heading(size: 24, weight: FontWeight.w800)),
                          ],
                        ),
                      ),
                      Text(
                        _left > 0 ? '$_left to review' : '',
                        style: Ex.text(size: 14, weight: FontWeight.w600, color: kBody),
                      ),
                      const SizedBox(width: 16),
                      OutlinedButton(onPressed: () => Navigator.of(context).maybePop(), child: Text(_left > 0 ? 'Later' : 'Close')),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (_list.isEmpty)
                    _empty()
                  else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 280,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: Ex.white,
                            border: Border.all(color: kCardBorder),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                color: const Color(0xFFF6F5EF),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                child: Text(widget.student == null ? 'UNSURE ANSWERS' : 'ANSWERS', style: head),
                              ),
                              for (var i = 0; i < _list.length; i++) _listRow(i),
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: widget.student == null ? _cur.name : _where(_i),
                                      style: Ex.text(size: 17, weight: FontWeight.w700),
                                    ),
                                    TextSpan(
                                      text: ' · ${_i + 1} of ${_list.length}',
                                      style: Ex.text(size: 14, weight: FontWeight.w500, color: kMuted),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              _paper(),
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        Container(
                          width: 320,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Ex.white,
                            border: Border.all(color: kCardBorder),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _aiBox(),
                              const SizedBox(height: 20),
                              _stepper(),
                              const SizedBox(height: 16),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size.fromHeight(48),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: _settled(_i) ? null : _accept,
                                child: Text(_acceptLabel),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Enter confirms · − and + change the mark',
                                textAlign: TextAlign.center,
                                style: Ex.text(size: 12.5, color: kMuted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _listRow(int i) {
    final on = i == _i;
    final u = _list[i];
    return Material(
      color: on ? const Color(0xFFEEF0F6) : Ex.white,
      child: InkWell(
        onTap: () {
          setState(() => _i = i);
          _focus.requestFocus();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              top: const BorderSide(color: kLine),
              left: BorderSide(color: on ? Ex.ink : Colors.transparent, width: 3),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _done.contains(i)
                      ? const Color(0xFF00897B)
                      : on
                      ? Ex.ink
                      : const Color(0xFFD5D2C8),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.student == null ? u.name : _where(i), style: Ex.text(size: 14, weight: FontWeight.w600)),
                    Text(
                      !_done.contains(i)
                          ? 'To check'
                          : u.byTeacher
                          ? 'Confirmed'
                          : 'Marked by AI',
                      style: Ex.text(size: 12.5, color: kMuted),
                    ),
                  ],
                ),
              ),
              Text('${_score(i)} / ${u.max}', style: Ex.text(size: 13, weight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}
