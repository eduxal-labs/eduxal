// AI mark review: AI marks not reviewed yet (results.marker = 0, status 1 marked), one at a
// time, with the scanned answer, why the AI was unsure, the marking scheme and a stepper to change
// the mark before confirming. Confirming an unchanged mark is results.review; a changed one is
// results.override with the new total. Each confirm is its own action, so leaving keeps what was
// confirmed. Phone: one answer per screen, confirm at the bottom. Desktop: three panes (list of
// answers, scanned answer, mark and scheme), Enter confirms and − / + change the mark.

import 'package:eduxal_core/eduxal_core.dart' hide Icons;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'classes_data.dart';
import 'classes_ui.dart';

class _Unsure {
  _Unsure({required this.student, required this.name, required this.ai, required this.max, required this.total, this.question, this.why});
  final String student;
  final String name;

  /// The AI's mark for the answer under review (or for the whole paper when there is no answer row).
  final int ai;
  final int max;

  /// The result's total score, which a changed mark moves by the difference.
  final int total;
  final String? question;
  final String? why;
}

class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key, required this.item});
  final String item;
  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  bool _loaded = false;
  String _title = 'Work';
  String _stream = '';
  int _aiMarked = 0;
  List<_Unsure> _list = [];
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
    final head = db.first('SELECT title, marks, allocation FROM assessments WHERE id = ? UNION ALL SELECT title, marks, allocation FROM homeworks WHERE id = ?', [id, id]);
    _title = w?.title ?? (head?['title'] as String?) ?? 'Work';
    final marks = w?.marks ?? (head?['marks'] as int?) ?? 0;
    final alloc = head?['allocation'];
    _stream = w?.streamName ?? (alloc == null ? '' : streamName(db, hexOf(db.value('SELECT stream FROM allocations WHERE id = ?', [alloc]))));
    _aiMarked = db.count('SELECT count(*) FROM results WHERE item = ? AND marker = 0', [id]);
    _list = [
      for (final r in db.select(
        'SELECT r.student, r.score, st.name FROM results r JOIN students st ON st.id = r.student WHERE r.item = ? AND r.marker = 0 AND r.status = 1 ORDER BY st.name',
        [id],
      ))
        () {
          final a = db.first('SELECT question, score, marks, feedback FROM answers WHERE student = ? AND item = ? ORDER BY (marks - score) DESC LIMIT 1', [r['student'], id]);
          final total = (r['score'] as int?) ?? 0;
          return _Unsure(
            student: hexOf(r['student']),
            name: (r['name'] as String?) ?? 'Student',
            ai: a == null ? total : (a['score'] as int?) ?? 0,
            max: a == null ? marks : (a['marks'] as int?) ?? marks,
            total: total,
            question: a == null ? null : hexOf(a['question']),
            why: a?['feedback'] as String?,
          );
        }(),
    ];
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  _Unsure get _cur => _list[_i];
  int _score(int i) => _scores[i] ?? _list[i].ai;
  int get _left => _list.length - _done.length;

  void _bump(int d) {
    if (_list.isEmpty || _done.contains(_i)) return;
    setState(() => _scores[_i] = (_score(_i) + d).clamp(0, _cur.max));
  }

  void _accept() {
    if (_list.isEmpty || _done.contains(_i)) return;
    final s = School.of(context);
    final u = _cur;
    final score = _score(_i);
    final now = DateTime.now().millisecondsSinceEpoch;
    final st = bytesOf(u.student);
    final item = bytesOf(widget.item);
    if (score == u.ai) {
      s.sync.act('results', 'review', ResultsReview(student: st, item: item), what: 'Confirmed the AI mark for ${u.name} in $_title', local: (l) {
        patch(l, s.db, 'results', {'student': st, 'item': item}, {'status': 2, 'updated': now});
      });
    } else {
      final total = (u.total + score - u.ai).clamp(0, 1 << 30);
      s.sync.act('results', 'override', ResultsOverride(student: st, item: item, score: Int64(total)), what: 'Changed ${u.name}\'s mark in $_title to $total', local: (l) {
        patch(l, s.db, 'results', {'student': st, 'item': item}, {'score': total, 'marker': 1, 'status': 2, 'updated': now});
        if (u.question != null) patch(l, s.db, 'answers', {'student': st, 'item': item, 'question': bytesOf(u.question!)}, {'score': score, 'updated': now});
      });
    }
    setState(() => _done.add(_i));
    if (_left == 0) {
      done('All ${plural(_list.length, 'mark')} confirmed. $_title is ready to release.', offline: !s.sync.online);
      Navigator.of(context).pop();
      return;
    }
    for (var k = 1; k <= _list.length; k++) {
      final j = (_i + k) % _list.length;
      if (!_done.contains(j)) {
        setState(() => _i = j);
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

  String get _acceptLabel => _done.contains(_i) ? 'Confirmed' : 'Confirm ${_score(_i)} of ${_cur.max}';

  @override
  Widget build(BuildContext context) => isWide(context) ? _desktop(context) : _phone(context);

  Widget _paper() => PaperBox(
    question: _cur.question == null ? '$_title · whole paper' : '$_title · one answer',
    placeholder: 'The scanned answer shows here once the marked sheet is on this device.',
  );

  Widget _aiBox() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: Tint.amber.bg, borderRadius: BorderRadius.circular(12)),
        child: Text.rich(
          TextSpan(
            style: Ex.text(size: 14, color: const Color(0xFF6B4100), height: 1.45),
            children: [
              TextSpan(text: 'Why the AI was unsure. ', style: Ex.text(size: 14, weight: FontWeight.w700, color: const Color(0xFF6B4100))),
              TextSpan(text: _cur.why ?? 'The AI marked this answer but was not confident. Check it against the scheme.'),
            ],
          ),
        ),
      ),
      const SizedBox(height: 10),
      Text.rich(
        TextSpan(
          style: Ex.text(size: 13, color: kMuted, height: 1.45),
          children: [
            TextSpan(text: 'Marking scheme: ', style: Ex.text(size: 13, weight: FontWeight.w600, color: kBody)),
            TextSpan(text: 'up to ${plural(_cur.max, 'mark')} for this ${_cur.question == null ? 'paper' : 'answer'}. The AI gave ${_cur.ai}.'),
          ],
        ),
      ),
    ],
  );

  Widget _stepper() {
    final changed = _score(_i) != _cur.ai;
    Widget round(String label, String tip, VoidCallback f) => Tooltip(
      message: tip,
      child: SizedBox(
        width: 48,
        height: 48,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(shape: const CircleBorder(), padding: EdgeInsets.zero, side: const BorderSide(color: Color(0xFFD5D2C8))),
          onPressed: _done.contains(_i) ? null : f,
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
                    TextSpan(text: '${_score(_i)} ', style: Ex.heading(size: 30, weight: FontWeight.w800)),
                    TextSpan(text: '/ ${_cur.max}', style: Ex.heading(size: 18, weight: FontWeight.w600, color: kMuted)),
                  ],
                ),
              ),
              SizedBox(height: 16, child: changed ? Text('Changed by you', style: Ex.text(size: 12, weight: FontWeight.w600, color: Tint.amber.fg)) : null),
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
    child: Note('Nothing to review in $_title. Every mark the AI was unsure about has been confirmed.', tint: Tint.teal, icon: Icons.check_circle_outline),
  );

  // ---------- phone ----------

  Widget _phone(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: 'Back, keeping what you confirmed', onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.arrow_back)),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Review AI marks', style: Ex.heading(size: 16)),
            Text([_title, _stream, if (_list.isNotEmpty) '$_left left'].where((x) => x.isNotEmpty).join(' · '), style: Ex.text(size: 12.5, color: kMuted)),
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
                              child: Container(
                                height: 4,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(2),
                                  color: _done.contains(i) ? const Color(0xFF00897B) : i == _i ? Ex.ink : const Color(0xFFD5D2C8),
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
                          Expanded(child: Text(_cur.name, style: Ex.text(size: 17, weight: FontWeight.w700))),
                          Text('${_i + 1} of ${_list.length}', style: Ex.text(size: 13, weight: FontWeight.w600, color: kMuted)),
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
                  decoration: const BoxDecoration(color: Ex.white, border: Border(top: BorderSide(color: kCardBorder))),
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                  child: SafeArea(
                    top: false,
                    child: FilledButton(
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      onPressed: _done.contains(_i) ? null : _accept,
                      child: Text(_acceptLabel, style: Ex.text(size: 17, weight: FontWeight.w700, color: Ex.white)),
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
                            Text(['Classes', if (_stream.isNotEmpty) _stream, _title].join(' / '), style: Ex.text(size: 13, weight: FontWeight.w500, color: kMuted)),
                            const SizedBox(height: 2),
                            Text('Review AI marks', style: Ex.heading(size: 24, weight: FontWeight.w800)),
                          ],
                        ),
                      ),
                      Text('$_aiMarked marked by AI · $_left to review', style: Ex.text(size: 14, weight: FontWeight.w600, color: kBody)),
                      const SizedBox(width: 16),
                      OutlinedButton(onPressed: () => Navigator.of(context).maybePop(), child: const Text('Finish later')),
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
                          decoration: BoxDecoration(color: Ex.white, border: Border.all(color: kCardBorder), borderRadius: BorderRadius.circular(14)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(color: const Color(0xFFF6F5EF), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), child: Text('UNSURE ANSWERS', style: head)),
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
                                    TextSpan(text: _cur.name, style: Ex.text(size: 17, weight: FontWeight.w700)),
                                    TextSpan(text: ' · ${_i + 1} of ${_list.length}', style: Ex.text(size: 14, weight: FontWeight.w500, color: kMuted)),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              _paper(),
                              const SizedBox(height: 10),
                              Text('Cut from the scanned sheet. Open the full page to see the rest of the paper.', style: Ex.text(size: 13, color: kMuted)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        Container(
                          width: 320,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(color: Ex.white, border: Border.all(color: kCardBorder), borderRadius: BorderRadius.circular(14)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _aiBox(),
                              const SizedBox(height: 20),
                              _stepper(),
                              const SizedBox(height: 16),
                              FilledButton(
                                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                                onPressed: _done.contains(_i) ? null : _accept,
                                child: Text(_acceptLabel),
                              ),
                              const SizedBox(height: 10),
                              Text('Enter confirms · − and + change the mark', textAlign: TextAlign.center, style: Ex.text(size: 12.5, color: kMuted)),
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
          decoration: BoxDecoration(border: Border(top: const BorderSide(color: kLine), left: BorderSide(color: on ? Ex.ink : Colors.transparent, width: 3))),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(shape: BoxShape.circle, color: _done.contains(i) ? const Color(0xFF00897B) : on ? Ex.ink : const Color(0xFFD5D2C8)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(u.name, style: Ex.text(size: 14, weight: FontWeight.w600)),
                    Text(_done.contains(i) ? 'Confirmed' : u.question == null ? 'Whole paper' : 'One answer', style: Ex.text(size: 12.5, color: kMuted)),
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
