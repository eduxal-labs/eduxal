// The state of the steps of an automatic exam, and how the draft is kept: after a change (a little later) and when a step is left, the plan is sent to
// the school (exam_work.start the first time, then exam_work.save), so it is there again later and on another device, and written on this device at once.

import 'dart:async';

import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart';

import '../content/store.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/scope.dart';
import 'exam_data.dart';
import 'plan.dart';

const stepWords = ['Name and dates', 'Grades', 'Subjects and papers', 'What it covers', 'Days and times', 'Rooms and invigilators', 'Rules', 'Check and make'];

class StepsCtl extends ChangeNotifier {
  StepsCtl(this.s, {this.exam, required this.term, required this.plan, required this.name, required this.starts, required this.ends, this.step = 0}) {
    _sig = exam == null ? '' : _signature();
  }
  final SchoolCtx s;

  /// The exam (hex) once it has been made; before that the steps are only on this screen.
  String? exam;
  String? term;
  String name;
  int starts;
  int ends;
  ExamPlan plan;
  int step;
  String _sig = '';
  Timer? _timer;
  bool _gone = false;

  /// Questions each topic has on this device, kept while the steps are open (topic id to marks of each question).
  final Map<String, Future<List<({String id, int marks, String? lesson, int difficulty})>>> supply = {};

  int get termNumber => term == null ? 0 : ((s.db.value('SELECT number FROM terms WHERE id = ?', [bytesOf(term!)]) as int?) ?? 0);

  Future<List<({String id, int marks, String? lesson, int difficulty})>> questionsOf(String topic) => supply.putIfAbsent(topic, () async {
    try {
      final c = await contentStoreFor(s.id).topic(topic);
      return [for (final q in c.questions) (id: q.id, marks: q.marks, lesson: q.lesson, difficulty: q.difficulty)];
    } catch (_) {
      return const [];
    }
  });

  String _signature() => '$step|$name|$term|$starts|$ends|${plan.encode()}';

  /// Something changed: tell the screen, and keep the draft in a moment.
  void changed() {
    notifyListeners();
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 1500), keep);
  }

  bool get ready => name.trim().isNotEmpty && term != null && ends >= starts;

  /// Send the draft now (when it differs from what was sent). The exam is made the first time. Returns false while it cannot be (no name or term yet).
  bool keep() {
    _timer?.cancel();
    if (_gone) return false;
    if (exam == null && !ready) return false;
    final sig = _signature();
    if (sig == _sig) return true;
    _sig = sig;
    final now = DateTime.now().millisecondsSinceEpoch;
    final text = plan.encode();
    final termId = bytesOf(term!);
    final cut = ends - (ends % 86400000);
    if (exam == null) {
      final id = newId();
      exam = hexOf(id);
      s.sync.act(
        'exam_work',
        'start',
        ExamWorkStart(id: id, name: name.trim(), term: termId, starts: Int64(starts), ends: Int64(cut + 86400000 - 1), kind: Int64(kindAutomatic), plan: text),
        what: 'Start the exam ${name.trim()}',
        local: (l) {
          l.put('exams', {'id': id, 'name': name.trim(), 'term': termId, 'starts': starts, 'ends': cut + 86400000 - 1, 'status': 0, 'staff': s.meBytes, 'created': now, 'updated': now, 'kind': kindAutomatic});
          l.put('exam_setups', {'exam': id, 'kind': kindAutomatic, 'step': step, 'plan': text, 'staff': s.meBytes, 'created': now, 'updated': now});
        },
      );
      return true;
    }
    final id = bytesOf(exam!);
    s.sync.act(
      'exam_work',
      'save',
      ExamWorkSave(exam: id, step: Int64(step), plan: text, name: name.trim(), term: termId, starts: Int64(starts), ends: Int64(cut + 86400000 - 1)),
      what: 'Keep the draft of ${name.trim()}',
      quiet: true,
      local: (l) {
        l.put('exams', {'id': id, 'name': name.trim(), 'term': termId, 'starts': starts, 'ends': cut + 86400000 - 1, 'updated': now});
        l.put('exam_setups', {'exam': id, 'step': step, 'plan': text, 'updated': now});
      },
    );
    return true;
  }

  /// The page is going: send what has not been sent (after the tree is done, so that nothing is rebuilt in the middle of it), then let go.
  void finish() => Future.microtask(() {
    keep();
    dispose();
  });

  @override
  void dispose() {
    _gone = true;
    _timer?.cancel();
    super.dispose();
  }
}
