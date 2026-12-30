// Set new work in three steps: (1) what and who: assessment (one topic or lesson) or homework
// (several topics), the class and subject (whatever the school lets this user set work for), the topic from the
// curriculum's topics and lessons; (2) questions: marks, time, own gaps, and whether every student gets the same
// questions or each their own; (3) title and due date, then CHECK (work/check_page.dart). The work is made as a draft:
// assessments.create (AssessmentsCreate) or homeworks.set (HomeworksSet), with the row written locally at once. Nothing is
// printed, saved or downloaded by itself: papers are made only when someone asks for them on the work page.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/days.dart';
import '../content/paper_pdf.dart' show paperTime, suggestedMinutes;

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../work/check_page.dart';
import '../work/draft.dart';
import '../work/work_page.dart';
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
      const Line('For', 'A class and subject you may set work for'),
      const SizedBox(height: 8),
      const GroupTitle('Kind'),
      const SizedBox(height: 8),
      OptionTile(title: 'Assessment', meta: 'One topic or lesson. The same questions for everyone, or each student\'s own.', on: _kind == 0, onTap: () => setState(() => _kind = 0)),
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

  /// The class and subject when opened from a subject page.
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
  int _marks = 20;

  /// How long the paper is given; 0 = no time limit. Follows the marks until the teacher picks one; homework starts with none.
  int? _picked;
  static const _times = [15, 20, 25, 30, 35, 40, 45, 60, 75, 80, 90, 105, 120, 135, 150, 180];
  int get _minutes {
    if (_picked != null) return _picked!;
    if (_homework) return 0;
    final want = suggestedMinutes(_marks);
    return _times.reduce((a, b) => (b - want).abs() < (a - want).abs() ? b : a);
  }

  bool _gaps = true;
  bool _unreviewed = false;

  /// The same questions for everyone: the default for an assessment; homework defaults to each student's own. Until the teacher chooses.
  bool? _sameFor;
  bool get _same => _sameFor ?? !_homework;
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
    _classes = makeable(s.db, s.access);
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
                for (final l in s.db.select('SELECT id, name FROM lessons WHERE topic = ? ORDER BY position', [t['id']])) (hexOf(l['id']), (l['name'] as String?) ?? ''),
              ]),
          ];
    for (final t in _topics) {
      _names[t.id] = t.name;
    }
    _topic = _topics.firstOrNull?.id;
    _lesson = null;
    if (first) _hwTopics.addAll(_topics.take(1).map((t) => t.id));
    _suggestTitle();
  }

  _Topic? get _topicRow => _topics.where((t) => t.id == _topic).firstOrNull;

  String get _focusName {
    if (_homework) return [for (final id in _hwTopics) ?_names[id]].join(', ');
    final l = _topicRow?.lessons.where((x) => x.$1 == _lesson).firstOrNull;
    return l?.$2 ?? _topicRow?.name ?? '';
  }

  /// The name follows the chosen topic (or lesson) until the teacher types their own; clearing the
  /// field hands it back. It ends with a Roman number, as the same topic or lesson can be
  /// done many times: "Fractions I", then "Fractions II" …
  void _suggestTitle() {
    if (_titleEdited || _class == null) return;
    final s = School.of(context);
    final a = bytesOf(_class!.allocation);
    if (_homework) {
      final used = {for (final r in s.db.select('SELECT title FROM homeworks WHERE allocation = ?', [a])) '${r['title']}'};
      _title.text = _hwTopics.isEmpty ? '' : workName('${shortSubject(_class!.subjectName)} homework · $_focusName', 0, used);
      return;
    }
    final item = _lesson ?? _topic;
    if (item == null) {
      _title.text = '';
      return;
    }
    final used = {for (final r in s.db.select('SELECT title FROM assessments WHERE allocation = ?', [a])) '${r['title']}'};
    _title.text = workName(_focusName, s.db.count('SELECT count(*) FROM assessments WHERE allocation = ? AND item = ?', [a, bytesOf(item)]), used);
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

  /// Makes the work as a draft, writes it here at once, and opens CHECK: the questions as the students will see them. Nothing is printed.
  void _create() {
    final s = School.of(context);
    final c = _class!;
    if (_title.text.trim().isEmpty) _suggestTitle();
    final title = _title.text.trim().isEmpty ? 'New work' : _title.text.trim();
    final id = newId();
    final now = DateTime.now().millisecondsSinceEpoch;
    final same = _same;
    if (_homework) {
      final items = [for (final t in _hwTopics) HomeworksSet_ItemsItem(item: bytesOf(t), kind: Int64(0))];
      s.sync.act(
        'homeworks',
        'set',
        HomeworksSet(id: id, allocation: bytesOf(c.allocation), title: title, marks: Int64(_marks), due: Int64(_due), items: items, minutes: _minutes == 0 ? null : Int64(_minutes), shared: same, draft: true),
        what: 'Started $title for ${c.streamName}',
        local: (l) {
          l.put('homeworks', {'id': id, 'allocation': bytesOf(c.allocation), 'title': title, 'marks': _marks, 'due': _due, 'minutes': _minutes == 0 ? null : _minutes, 'shared': same ? 1 : 0, 'accepted': null, 'created': now, 'updated': now});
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
        AssessmentsCreate(id: id, allocation: bytesOf(c.allocation), item: item, kind: Int64(kind), title: title, marks: Int64(_marks), due: Int64(_due), minutes: _minutes == 0 ? null : Int64(_minutes), shared: same, draft: true),
        what: 'Started $title for ${c.streamName}',
        local: (l) {
          l.put('assessments', {
            'id': id,
            'allocation': bytesOf(c.allocation),
            'item': item,
            'kind': kind,
            'title': title,
            'marks': _marks,
            'minutes': _minutes == 0 ? null : _minutes,
            'due': _due,
            'shared': same ? 1 : 0,
            'accepted': null,
            'created': now,
            'updated': now,
          });
        },
      );
    }
    setState(() => _touched = false);
    final settings = DraftSettings(gaps: _gaps && !same, unreviewed: _unreviewed && s.access.test);
    Draft.keep(s, hexOf(id), settings);
    goReplace(context, CheckPage(item: hexOf(id), settings: settings, then: (c) => goReplace(c, WorkPage(item: hexOf(id)))));
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    const steps = ['What and who', 'Questions', 'Title and due'];
    final body = switch (_step) {
      1 => _step1(),
      2 => _step2(wide),
      _ => _step3(),
    };
    final rail = switch (_step) {
      1 => const [Note('Only classes and subjects you may set work for appear here.', tint: Tint.muted)],
      2 => [_same ? const Note('One set of questions, chosen from the published questions at the topic\'s middle level. You check them next, and can swap any question.', tint: Tint.muted) : _preview()],
      _ => [
        Narrow(_papers()),
        const SizedBox(height: 16),
        const Note('Next you check the questions, as the students will see them. Nothing is printed or saved until you ask for it.', tint: Tint.muted),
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
        nav: StepNav(first: _step == 1, last: _step == 3, onPrevious: _back, onNext: _next, onSave: _next, save: 'Check the questions'),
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
                  items: [(null, 'Whole topic'), for (final l in t.lessons) (l.$1, l.$2)],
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
          label: 'Total marks',
          hint: 'Each student gets questions that add up to this. If the topic has too few questions, a paper can come out lower.',
          child: _drop<int>(
            key: 'marks',
            value: _marks,
            items: [
              for (final n in [10, 15, 20, 25, 30, 40, 50, 60, 70, 80, 100]) (n, '$n marks'),
            ],
            onChanged: (v) => setState(() => _marks = v ?? 20),
          ),
        ),
        Field(
          label: 'Duration',
          hint: _homework ? 'Printed at the top of each paper' : 'Printed at the top of each paper. Suggested from the marks; change it if you like.',
          child: _drop<int>(
            key: 'minutes',
            value: _minutes,
            items: [(0, 'No time limit'), for (final n in _times) (n, paperTime(n))],
            onChanged: (v) => setState(() => _picked = v ?? 0),
          ),
        ),
        Field(
          label: 'Questions',
          hint: _same ? 'Every student gets the same questions, and a student who joins the class later does too.' : 'Each student gets questions pitched to them. You check each paper.',
          child: Column(
            key: const Key('questionsFor'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OptionTile(
                key: const Key('sameFor'),
                title: 'Same for everyone',
                meta: 'One set of questions for the whole class',
                on: _same,
                onTap: () => setState(() {
                  _sameFor = true;
                  _touched = true;
                }),
              ),
              OptionTile(
                key: const Key('differentFor'),
                title: 'Different for each student',
                meta: 'Pitched to each student, with questions on their own gaps',
                on: !_same,
                onTap: () => setState(() {
                  _sameFor = false;
                  _touched = true;
                }),
              ),
            ],
          ),
        ),
        if (!_same)
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile(
              key: const Key('ownGaps'),
              contentPadding: EdgeInsets.zero,
              value: _gaps,
              onChanged: (v) => setState(() => _gaps = v),
              title: Text('Give each student questions on their own gaps', style: Ex.text(size: 15, weight: FontWeight.w600)),
              subtitle: Text('Weaker topics from earlier work are mixed in', style: Ex.text(size: 13, color: kMuted)),
            ),
          ),
        // Only a Test school may use questions nobody has reviewed; each one is marked "Not reviewed" on the paper.
        if (School.of(context).access.test)
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile(
              key: const Key('includeUnreviewed'),
              contentPadding: EdgeInsets.zero,
              value: _unreviewed,
              onChanged: (v) => setState(() => _unreviewed = v),
              title: Text('Include unreviewed questions', style: Ex.text(size: 15, weight: FontWeight.w600)),
              subtitle: Text('Test school only. Each one is labelled “Not reviewed” on the paper.', style: Ex.text(size: 13, color: kMuted)),
            ),
          ),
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
      final ranked = [for (final p in pupils(s.db, s.access, c.stream, allocation: c.allocation)) (p, mastery(s.db, c.subject, student: p.id) ?? 50)]..sort((a, b) => a.$2.compareTo(b.$2));
      final pick = ranked.isEmpty ? <(Pupil, double)>[] : {ranked.first, ranked[ranked.length ~/ 2], ranked.last}.toList();
      final focus = _homework ? 'questions across the chosen topics' : _focusName;
      for (final (p, m) in pick) {
        final gap = weakestTopic(s.db, c.subject, p.id, except: _topic);
        String paper;
        if (m >= 75) {
          paper = '$_marks marks on $focus, harder';
        } else if (_gaps && gap != null) {
          final onGap = (_marks * 0.4).floor();
          paper = 'About ${_marks - onGap} marks on $focus${m < 50 ? ', easier' : ''} · $onGap on $gap (a gap)';
        } else {
          paper = '$_marks marks on $focus';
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
          title: _same ? plural(n, 'paper', 'papers, all the same') : plural(n, 'personal paper'),
          meta: 'Name and admission number on page 1, a QR code on every page and question, so scans sort themselves. Made when you ask.',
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

/// The name of new work: what it is on and a Roman number after the [before] times this class already did it: "Fractions I",
/// "Fractions II" … A name in [used] is never given again, also when earlier work was deleted or renamed.
String workName(String focus, int before, [Set<String> used = const {}]) {
  var n = before + 1;
  while (used.contains('$focus ${roman(n)}')) {
    n++;
  }
  return '$focus ${roman(n)}';
}

/// 1 -> I, 4 -> IV, 19 -> XIX.
String roman(int n) {
  const parts = [(1000, 'M'), (900, 'CM'), (500, 'D'), (400, 'CD'), (100, 'C'), (90, 'XC'), (50, 'L'), (40, 'XL'), (10, 'X'), (9, 'IX'), (5, 'V'), (4, 'IV'), (1, 'I')];
  final out = StringBuffer();
  for (final (value, letters) in parts) {
    while (n >= value) {
      out.write(letters);
      n -= value;
    }
  }
  return '$out';
}
