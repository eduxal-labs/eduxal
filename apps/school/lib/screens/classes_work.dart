// Set new work in three steps: (1) what and who: assessment (one topic or lesson) or homework
// (several topics), the class and subject (only allocations the user teaches), the topic from the
// curriculum's topics and lessons; (2) questions, with a preview of what three different students
// will get; (3) title, due date, then create and print (content/print_papers.dart builds each
// student's paper and the marking scheme as PDFs on this device). Actions: assessments.create (AssessmentsCreate) or homeworks.set
// (HomeworksSet), with the row written locally at once.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/days.dart';
import '../content/print_papers.dart';
import '../content/unreviewed.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'classes_data.dart';
import 'classes_ui.dart';

/// The first choice: assessment or homework. Calls `onPick` with 0 or 1.
class KindChoice extends StatefulWidget {
  const KindChoice({super.key, required this.onPick});
  final void Function(int kind) onPick;
  @override
  State<KindChoice> createState() => _KindChoiceState();
}

class _KindChoiceState extends State<KindChoice> {
  int _kind = 0;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Line('For', 'A class and subject you teach'),
      const SizedBox(height: 8),
      const GroupTitle('Kind'),
      const SizedBox(height: 8),
      OptionTile(title: 'Assessment', meta: 'One topic or lesson. Each student gets questions on their own gaps.', on: _kind == 0, onTap: () => setState(() => _kind = 0)),
      OptionTile(title: 'Homework', meta: 'Several topics or lessons, with a due date', on: _kind == 1, onTap: () => setState(() => _kind = 1)),
      const SizedBox(height: 8),
      Align(
        alignment: Alignment.centerRight,
        child: ArrowSquare(next: true, onPressed: () => widget.onPick(_kind)),
      ),
    ],
  );
}

class NewWorkPage extends StatefulWidget {
  const NewWorkPage({super.key, required this.homework, this.allocation, this.given, this.step = 1});
  final bool homework;
  final String? allocation;

  /// The class and subject when opened from a subject page by someone who may set work there
  /// without teaching it (a head of department, the principal).
  final Taught? given;

  /// Step to open at (development screenshots).
  final int step;
  @override
  State<NewWorkPage> createState() => _NewWorkPageState();
}

class _Topic {
  _Topic(this.id, this.name, this.lessons);
  final String id;
  final String name;
  final List<(String, String)> lessons;
}

class _NewWorkPageState extends State<NewWorkPage> {
  bool _loaded = false;
  late int _step = widget.step;
  late bool _homework = widget.homework;
  List<Taught> _classes = [];
  Taught? _class;
  List<_Topic> _topics = [];
  String? _topic;
  String? _lesson;
  final Set<String> _hwTopics = {};

  /// Where topics may come from: this grade's subject and the same subject in earlier grades of the
  /// curriculum (grade id, grade name, subject id), this grade first.
  List<(String, String, String)> _sources = [];
  String? _source;
  final Map<String, String> _names = {};

  /// Lessons nobody has reviewed yet (a Test school's pickers label them).
  final Set<String> _unreviewedLessons = {};
  int _questions = 10;
  bool _gaps = true;
  final _title = TextEditingController();
  bool _titleEdited = false;
  late int _due = _defaultDue();
  bool _touched = false;

  int _defaultDue() {
    var d = DateTime.now().add(Duration(days: widget.homework ? 2 : 3));
    d = nextSchoolDay(d);
    return DateTime(d.year, d.month, d.day, 16).millisecondsSinceEpoch;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final s = School.of(context);
    _classes = taught(s.db, s.access);
    final given = widget.given;
    if (given != null && !_classes.any((c) => c.allocation == given.allocation)) _classes = [given, ..._classes];
    _class = _classes.where((t) => t.allocation == widget.allocation).firstOrNull ?? _classes.firstOrNull;
    _loadTopics();
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _loadTopics() {
    final s = School.of(context);
    final c = _class;
    _sources = [];
    if (c != null) {
      final me = s.db.first('SELECT sub.name, g.curriculum, g.position FROM subjects sub JOIN grades g ON g.id = sub.grade WHERE sub.id = ?', [bytesOf(c.subject)]);
      if (me != null) {
        _sources = [
          for (final r in s.db.select(
            'SELECT sub.id, g.id AS grade, g.name FROM subjects sub JOIN grades g ON g.id = sub.grade WHERE g.curriculum = ? AND g.position <= ? AND lower(sub.name) = lower(?) ORDER BY g.position DESC',
            [me['curriculum'], me['position'], me['name']],
          ))
            (hexOf(r['grade']), (r['name'] as String?) ?? '', hexOf(r['id'])),
        ];
      }
      if (!_sources.any((x) => x.$3 == c.subject)) _sources = [('', '', c.subject), ..._sources];
    }
    _source = _sources.firstOrNull?.$3;
    _hwTopics.clear();
    _loadSource(first: true);
  }

  /// The topics of the chosen grade's subject. Homework keeps topics picked in other grades, so one
  /// piece of work can mix them; an assessment takes the first topic of the grade shown.
  void _loadSource({bool first = false}) {
    final s = School.of(context);
    final sub = _source;
    _topics = sub == null
        ? []
        : [
            for (final t in s.db.select('SELECT id, name FROM topics WHERE subject = ? ORDER BY position', [bytesOf(sub)]))
              _Topic(hexOf(t['id']), (t['name'] as String?) ?? '', [
                // a lesson with no version has nothing to teach from; one nobody reviewed is labelled in a Test school
                for (final l in s.db.select('SELECT id, name, unreviewed FROM lessons WHERE topic = ? AND content IS NOT NULL ORDER BY position', [t['id']]))
                  (hexOf(l['id']), (l['name'] as String?) ?? ''),
              ]),
          ];
    for (final t in _topics) {
      _names[t.id] = t.name;
    }
    final s2 = School.of(context);
    _unreviewedLessons
      ..clear()
      ..addAll([for (final r in s2.db.select('SELECT id FROM lessons WHERE unreviewed = 1')) hexOf(r['id'])]);
    _topic = _topics.firstOrNull?.id;
    _lesson = null;
    if (first) _hwTopics.addAll(_topics.take(1).map((t) => t.id));
    _suggestTitle();
  }

  _Topic? get _topicRow => _topics.where((t) => t.id == _topic).firstOrNull;
  int get _marks => _questions * 2;

  String get _focusName {
    if (_homework) return [for (final id in _hwTopics) ?_names[id]].join(', ');
    final l = _topicRow?.lessons.where((x) => x.$1 == _lesson).firstOrNull;
    return l?.$2 ?? _topicRow?.name ?? '';
  }

  /// The name follows the chosen topic (or lesson) until the teacher types their own; clearing the
  /// field hands it back. A topic or lesson this class was already assessed on gets its redo number:
  /// "Fractions", then "Fractions · Redo 1", "Fractions · Redo 2" …
  void _suggestTitle() {
    if (_titleEdited || _class == null) return;
    final s = School.of(context);
    final a = bytesOf(_class!.allocation);
    if (_homework) {
      final n = 1 + s.db.count('SELECT count(*) FROM homeworks WHERE allocation = ?', [a]);
      _title.text = '${shortSubject(_class!.subjectName)} homework $n · $_focusName';
      return;
    }
    final item = _lesson ?? _topic;
    if (item == null) {
      _title.text = '';
      return;
    }
    _title.text = assessmentName(_focusName, s.db.count('SELECT count(*) FROM assessments WHERE allocation = ? AND item = ?', [a, bytesOf(item)]));
  }

  bool get _ready => _class != null && (_homework ? _hwTopics.isNotEmpty : _topic != null);

  Future<void> _back() async {
    if (_step > 1) {
      setState(() => _step--);
      return;
    }
    final nav = Navigator.of(context);
    if (!_touched) {
      nav.pop();
      return;
    }
    final ok = await confirm(context, title: 'Leave without setting the work?', body: 'What you chose here will be lost.', yes: 'Leave', no: 'Keep', danger: true);
    if (ok && mounted) {
      setState(() => _touched = false);
      nav.pop();
    }
  }

  void _next() {
    if (!_ready) {
      toast(_class == null ? 'You do not teach a class here yet.' : 'Pick a topic first.', bad: true);
      return;
    }
    if (_step < 3) {
      setState(() {
        _step++;
        _touched = true;
      });
      return;
    }
    _create();
  }

  void _create() {
    final s = School.of(context);
    final c = _class!;
    if (_title.text.trim().isEmpty) _suggestTitle();
    final title = _title.text.trim().isEmpty ? 'New work' : _title.text.trim();
    final id = newId();
    final now = DateTime.now().millisecondsSinceEpoch;
    if (_homework) {
      final items = [for (final t in _hwTopics) HomeworksSet_ItemsItem(item: bytesOf(t), kind: Int64(0))];
      s.sync.act(
        'homeworks',
        'set',
        HomeworksSet(id: id, allocation: bytesOf(c.allocation), title: title, marks: Int64(_marks), due: Int64(_due), items: items),
        what: 'Set $title for ${c.streamName}',
        local: (l) {
          l.put('homeworks', {'id': id, 'allocation': bytesOf(c.allocation), 'title': title, 'marks': _marks, 'due': _due, 'created': now, 'updated': now});
          for (final t in _hwTopics) {
            l.put('coverage', {'homework': id, 'item': bytesOf(t), 'kind': 0});
          }
        },
      );
    } else {
      final item = bytesOf(_lesson ?? _topic!);
      final kind = _lesson == null ? 0 : 1;
      s.sync.act(
        'assessments',
        'create',
        AssessmentsCreate(id: id, allocation: bytesOf(c.allocation), item: item, kind: Int64(kind), title: title, marks: Int64(_marks), due: Int64(_due)),
        what: 'Created $title for ${c.streamName}',
        local: (l) {
          l.put('assessments', {
            'id': id,
            'allocation': bytesOf(c.allocation),
            'item': item,
            'kind': kind,
            'title': title,
            'marks': _marks,
            'due': _due,
            'created': now,
            'updated': now,
          });
        },
      );
    }
    setState(() => _touched = false);
    done('$title created.', offline: !s.sync.online);
    Navigator.of(context).pop();
    // then the personal papers and the marking scheme, as PDFs to print
    printPapers(
      s,
      item: hexOf(id),
      title: title,
      subject: c.subject,
      subjectName: c.subjectName,
      stream: c.stream,
      streamName: c.streamName,
      topics: _homework ? _hwTopics.toList() : [_topic!],
      lesson: _homework ? null : _lesson,
      count: _questions,
      gaps: _gaps,
      due: longDay(_due),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    const steps = ['What and who', 'Questions', 'Print'];
    final body = switch (_step) {
      1 => _step1(),
      2 => _step2(wide),
      _ => _step3(),
    };
    final rail = switch (_step) {
      1 => const [Note('Only classes and subjects you are allocated appear here.', tint: Tint.muted)],
      2 => [_preview()],
      _ => [
        Narrow(_papers()),
        const SizedBox(height: 16),
        const Note('Printing needs a printer on this device or network. You can also save the PDF and print later.', tint: Tint.muted),
      ],
    };
    return PopScope(
      canPop: _step == 1 && !_touched,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: DrillPage(
        title: 'Set new work',
        subtitle: 'Step $_step of 3 · ${steps[_step - 1]}',
        nav: StepNav(first: _step == 1, last: _step == 3, onPrevious: _back, onNext: _next, onSave: _next),
        rail: wide ? rail : const [],
        children: [
          _Steps(step: _step),
          ...body,
          if (!wide) ...[const SizedBox(height: 16), ...rail],
        ],
      ),
    );
  }

  InputDecoration get _box => InputDecoration(
    isDense: true,
    filled: true,
    fillColor: Ex.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Color(0xFFD5D2C8)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Color(0xFFD5D2C8)),
    ),
  );

  Widget _drop<T>({required String key, required T? value, required List<(T, String)> items, required ValueChanged<T?> onChanged}) => DropdownButtonFormField<T>(
    key: ValueKey('$key:$value'),
    initialValue: value,
    isExpanded: true,
    decoration: _box,
    items: [
      for (final i in items)
        DropdownMenuItem<T>(
          value: i.$1,
          child: Text(i.$2, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: (v) {
      _touched = true;
      onChanged(v);
    },
  );

  List<Widget> _step1() {
    final t = _topicRow;
    return [
      FormCard(
        children: [
          Field(
            label: 'Kind',
            child: _drop<bool>(
              key: 'kind',
              value: _homework,
              items: const [(false, 'Assessment · one topic or lesson'), (true, 'Homework · several topics')],
              onChanged: (v) => setState(() {
                _homework = v ?? false;
                _suggestTitle();
              }),
            ),
          ),
          Field(
            label: 'Class',
            child: _classes.isEmpty
                ? Text('You do not teach a class here yet.', style: Ex.text(size: 14, color: kMuted))
                : _drop<String>(
                    key: 'class',
                    value: _class?.allocation,
                    items: [for (final c in _classes) (c.allocation, '${c.streamName} · ${plural(c.size, 'student')} · ${c.subjectName}')],
                    onChanged: (v) => setState(() {
                      _class = _classes.firstWhere((c) => c.allocation == v);
                      _loadTopics();
                    }),
                  ),
          ),
          if (_sources.length > 1)
            Field(
              label: 'Grade',
              hint: _homework ? 'Topics can come from this grade and earlier ones, mixed' : 'The topic can come from this grade or an earlier one',
              child: Align(
                alignment: Alignment.centerLeft,
                child: Segments<String>(
                  items: [for (final x in _sources) (x.$3, x.$2)],
                  value: _source ?? _sources.first.$3,
                  expand: false,
                  onChanged: (v) => setState(() {
                    _source = v;
                    _loadSource();
                  }),
                ),
              ),
            ),
          if (_homework && _hwTopics.any((id) => !_topics.any((t) => t.id == id)))
            Field(
              label: 'Picked in other grades',
              child: Text(
                [
                  for (final id in _hwTopics)
                    if (!_topics.any((t) => t.id == id)) ?_names[id],
                ].join(', '),
                style: Ex.text(size: 14, color: kBody),
              ),
            ),
          if (_topics.isEmpty)
            Field(
              label: 'Topic',
              child: Text('No topics for ${_class?.subjectName ?? 'this subject'} on this device yet.', style: Ex.text(size: 14, color: kMuted)),
            )
          else if (!_homework) ...[
            Field(
              label: 'Topic',
              hint: 'From the curriculum for ${_class?.subjectName ?? 'this subject'}',
              child: _drop<String>(
                key: 'topic',
                value: _topic,
                items: [for (final t in _topics) (t.id, t.name)],
                onChanged: (v) => setState(() {
                  _topic = v;
                  _lesson = null;
                  _suggestTitle();
                }),
              ),
            ),
            if (t != null && t.lessons.isNotEmpty)
              Field(
                label: 'Lesson',
                hint: 'Optional · leave as the whole topic to cover all of it',
                child: _drop<String?>(
                  key: 'lesson',
                  value: _lesson,
                  items: [(null, 'Whole topic'), for (final l in t.lessons) (l.$1, '${l.$2}${showUnreviewed(School.of(context), _unreviewedLessons.contains(l.$1)) ? ' · $unreviewedLabel' : ''}')],
                  onChanged: (v) => setState(() {
                    _lesson = v;
                    _suggestTitle();
                  }),
                ),
              ),
          ] else
            Field(
              label: 'Topics',
              hint: 'Pick one or more',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final t in _topics)
                    FilterChip(
                      label: Text(t.name),
                      selected: _hwTopics.contains(t.id),
                      selectedColor: Ex.ink,
                      checkmarkColor: Ex.white,
                      labelStyle: Ex.text(size: 13.5, weight: FontWeight.w600, color: _hwTopics.contains(t.id) ? Ex.white : kBody),
                      onSelected: (on) => setState(() {
                        _touched = true;
                        on ? _hwTopics.add(t.id) : _hwTopics.remove(t.id);
                        _suggestTitle();
                      }),
                    ),
                ],
              ),
            ),
        ],
      ),
    ];
  }

  List<Widget> _step2(bool wide) => [
    FormCard(
      children: [
        Field(
          label: 'Questions for each student',
          child: _drop<int>(
            key: 'q',
            value: _questions,
            items: [
              for (final n in [5, 10, 15, 20]) (n, '$n'),
            ],
            onChanged: (v) => setState(() => _questions = v ?? 10),
          ),
        ),
        Field(
          label: 'Total marks',
          hint: '2 marks a question',
          child: Text('$_marks', style: Ex.text(size: 15, weight: FontWeight.w600)),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _gaps,
          onChanged: (v) => setState(() => _gaps = v ?? true),
          title: Text('Give each student questions on their own gaps', style: Ex.text(size: 15, weight: FontWeight.w600)),
          subtitle: Text('Weaker topics from earlier work are mixed in', style: Ex.text(size: 13, color: kMuted)),
        ),
        // A Test school's lists hold the questions nobody has reviewed yet; each one says so on the paper.
        if (School.of(context).access.test)
          const Padding(padding: EdgeInsets.only(bottom: 16), child: Note('Some questions may not be reviewed yet. Each one says $unreviewedLabel on the paper.', tint: Tint.muted)),
      ],
    ),
  ];

  /// What three different students would get: the weakest, one in the middle and the strongest
  /// in this subject. The papers themselves are chosen when printing (content/compose.dart).
  Widget _preview() {
    final s = School.of(context);
    final c = _class;
    final rows = <List<Object?>>[];
    if (c != null) {
      final ranked = [for (final p in pupils(s.db, s.access, c.stream)) (p, mastery(s.db, c.subject, student: p.id) ?? 50)]..sort((a, b) => a.$2.compareTo(b.$2));
      final pick = ranked.isEmpty ? <(Pupil, double)>[] : {ranked.first, ranked[ranked.length ~/ 2], ranked.last}.toList();
      final focus = _homework ? 'questions across the chosen topics' : _focusName;
      for (final (p, m) in pick) {
        final gap = weakestTopic(s.db, c.subject, p.id, except: _topic);
        String paper;
        if (m >= 75) {
          paper = '${(_questions * 0.7).round()} on $focus, harder · ${_questions - (_questions * 0.7).round()} word problems';
        } else if (_gaps && gap != null) {
          final main = (_questions * 0.6).round();
          paper = '$main on $focus${m < 50 ? ', easier' : ''} · ${_questions - main} on $gap (a gap)';
        } else {
          paper = '$_questions on $focus';
        }
        rows.add([p.name, paper]);
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TableCard(
          title: 'Preview: what 3 students will get',
          top: 0,
          cols: const [Col('Student', flex: 5), Col('Their paper', flex: 9)],
          rows: rows,
          empty: 'No students in this class yet.',
        ),
        const SizedBox(height: 12),
        const Note('A guide. Each paper is chosen from the published questions when you print, pitched to the student and avoiding questions they already did.', tint: Tint.muted),
      ],
    );
  }

  List<Widget> _step3() => [
    FormCard(
      children: [
        Field(
          label: 'Title',
          child: TextField(
            controller: _title,
            decoration: _box,
            onChanged: (v) {
              // an emptied field goes back to following the topic (filled again on the next pick, or on save)
              _titleEdited = v.trim().isNotEmpty;
              _touched = true;
            },
          ),
        ),
        Field(
          label: 'Due',
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              alignment: Alignment.centerLeft,
              minimumSize: const Size.fromHeight(46),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: DateTime.fromMillisecondsSinceEpoch(_due),
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 180)),
              );
              if (d != null) setState(() => _due = DateTime(d.year, d.month, d.day, 16).millisecondsSinceEpoch);
            },
            icon: const Icon(Icons.event_outlined, size: 18),
            label: Text(longDay(_due)),
          ),
        ),
      ],
    ),
  ];

  Widget _papers() {
    final n = _class?.size ?? 0;
    return Group(
      title: 'Papers',
      top: 0,
      children: [
        Item(
          icon: Icons.description_outlined,
          title: plural(n, 'personal paper'),
          meta: 'Name and admission number on page 1, a QR code on every page and question, so scans sort themselves',
        ),
        const Item(icon: Icons.description_outlined, tint: Tint.muted, title: 'Marking scheme', meta: 'Answers and rubric points, for you'),
      ],
    );
  }
}

/// Three dots for the steps.
class _Steps extends StatelessWidget {
  const _Steps({required this.step});
  final int step;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Row(
      children: [
        for (var i = 1; i <= 3; i++) ...[
          if (i > 1) const SizedBox(width: 6),
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(2), color: i <= step ? Ex.ink : const Color(0xFFD5D2C8)),
            ),
          ),
        ],
      ],
    ),
  );
}

/// An assessment's name from its topic or lesson and how many times this class was already
/// assessed on it: "Fractions", then "Fractions · Redo 1", "Fractions · Redo 2" …
String assessmentName(String focus, int before) => before == 0 ? focus : '$focus · Redo $before';
