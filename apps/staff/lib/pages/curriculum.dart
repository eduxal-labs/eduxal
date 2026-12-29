// The curriculum tree: curriculums > grades > subjects > topics > lessons, with breadcrumbs
// (mirrors dashboard/src/pages/Curriculum.tsx). Every action is checked against the caller's roles on
// this node and its ancestors. The fifth level is the lesson page (lesson.dart).

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../names.dart';
import '../route_args.dart';
import '../session.dart';
import 'ai_content.dart' show ApprovalChip, approvalFilter, filterApproval;
import 'content_doc.dart';
import 'content_widgets.dart';
import 'curriculum_exams.dart';
import 'curriculum_files.dart';
import 'curriculum_parts.dart';
import 'lesson.dart';
import 'staff_shared.dart' show showSheet;

const curriculumLevels = ['curriculums', 'grades', 'subjects', 'topics', 'lessons'];

/// The + icon for adding a node of this level: the item's icon with a + (Geek, Dec 25: like the add-user button).
IconData addIcon(String? level) => switch (level) {
  'curriculums' => LucideIcons.bookPlus,
  'lessons' => LucideIcons.filePlus,
  _ => LucideIcons.folderPlus,
};

const levelSingular = {'curriculums': 'curriculum', 'grades': 'grade', 'subjects': 'subject', 'topics': 'topic', 'lessons': 'lesson'};
const _placeholder = {
  'curriculums': 'CBC',
  'grades': 'Grade 7',
  'subjects': 'Mathematics',
  'topics': 'Fractions',
  'lessons': 'Adding fractions with unlike denominators',
};
const _max = {'curriculums': 80, 'grades': 80, 'subjects': 80, 'topics': 120, 'lessons': 200};

/// Names seen in lists and paths, so breadcrumbs show at once while a node loads.
final _known = <String, String>{};

List<FieldSpec> _fieldsFor(String level, [Json? row]) => [
  FieldSpec('name', 'Name', required: true, max: _max[level], placeholder: _placeholder[level], value: row?.str('name') ?? ''),
  if (level == 'curriculums' || level == 'topics')
    FieldSpec('description', 'Description', type: FieldType.textarea, max: 2000, value: row?.str('description') ?? ''),
  if (level == 'lessons')
    FieldSpec('minutes', 'Planned minutes', type: FieldType.number, value: (row?.i('minutes') ?? 0) > 0 ? '${row!.i('minutes')}' : '', hint: 'From 1 to 600.'),
];

/// On edit, an emptied optional field is sent as null, which clears it.
Json _bodyOf(String level, Values v, {bool edit = false}) {
  final b = <String, dynamic>{'name': v.text('name')};
  if (level == 'curriculums' || level == 'topics') {
    final d = v.text('description');
    if (d != null) {
      b['description'] = d;
    } else if (edit) {
      b['description'] = null;
    }
  }
  if (level == 'lessons') {
    final m = v.text('minutes');
    if (m != null) {
      b['minutes'] = int.tryParse(m) ?? m;
    } else if (edit) {
      b['minutes'] = null;
    }
  }
  return b;
}

class CurriculumPage extends StatefulWidget {
  const CurriculumPage({super.key, this.args = const RouteArgs()});
  final RouteArgs args;
  @override
  State<CurriculumPage> createState() => _CurriculumPageState();
}

class _CurriculumPageState extends State<CurriculumPage> {
  List<Json>? _rows;
  String _approval = '';
  Object? _rowsError;
  Json? _current;

  /// The loaded node, only while it is the one the link names (never the previous page's node: the web's "Not found" bug).
  Json? get _here => _current != null && _depth > 0 && _current!.str('id') == _segs.last ? _current : null;
  Object? _currentError;

  /// Countries each curriculum is used in, from the list (GET of one curriculum has none). Read fresh, never cached on the node.
  Map<String, List<String>>? _offered;
  int _seq = 0;

  /// Inside a node: which tab shows, the child items or the node's staff (as the web).
  int _tab = 0;
  int? _people;
  int? _files;
  final _filesKey = GlobalKey<NodeFilesState>();
  String? _peopleOf;
  final _peopleKey = GlobalKey<PeopleHereState>();
  int? _papers;
  int? _grades;
  final _papersKey = GlobalKey<SubjectPapersState>();
  final _gradingKey = GlobalKey<GradingScaleState>();

  List<String> get _segs => [
    for (final k in ['p1', 'p2', 'p3', 'p4', 'p5']) widget.args.p(k),
  ].whereType<String>().where((s) => s.isNotEmpty).toList();
  int get _depth => _segs.length;
  List<Place> get _chain => [for (final (i, id) in _segs.indexed) (scope: levelScopes[i], object: id)];
  String _href(int upto) => '/curriculum${_segs.take(upto).map((s) => '/$s').join()}';
  String? get _childLevel => _depth < 5 ? curriculumLevels[_depth] : null;

  @override
  void initState() {
    super.initState();
    _load();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeNew());
  }

  @override
  void didUpdateWidget(covariant CurriculumPage old) {
    super.didUpdateWidget(old);
    final before = [
      for (final k in ['p1', 'p2', 'p3', 'p4', 'p5']) old.args.p(k),
    ].join('/');
    final now = [
      for (final k in ['p1', 'p2', 'p3', 'p4', 'p5']) widget.args.p(k),
    ].join('/');
    if (before != now) {
      setState(() {
        _rows = null;
        _rowsError = null;
        _current = null;
        _currentError = null;
      });
      _load();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeNew());
  }

  /// ?new=1 on the top level opens "Add a curriculum" (from the command palette).
  void _maybeNew() {
    if (!mounted || widget.args.q('new') == null) return;
    if (_depth == 0 && session.canAny('curriculums', 'create')) {
      setQuery(context, {'new': null});
      _add();
    }
  }

  void _load() {
    _loadRows();
    _loadCurrent();
    _loadOffered();
  }

  Future<void> _loadOffered() async {
    if (_depth > 1) return;
    try {
      final all = await api.curriculums();
      if (mounted) setState(() => _offered = {for (final c in all) c.str('id'): c.strings('countries')});
    } catch (_) {}
  }

  Future<List<String>> _offeredIn(String id) async =>
      (await api.curriculums()).where((c) => c.str('id') == id).firstOrNull?.strings('countries') ?? const <String>[];

  /// Curriculums have their own form, with the countries they are used in.
  Future<void> _curriculumForm([Json? row, VoidCallback? after]) async {
    List<String> before = const [];
    if (row != null) {
      try {
        before = await _offeredIn(row.str('id'));
      } catch (e) {
        toastError(e);
        return;
      }
    }
    if (!mounted) return;
    final out = await showSheet<({String id, String name})>(context, (_) => CurriculumForm(row: row, before: before), maxWidth: 520);
    if (out == null) return;
    rememberPlace(levelScopes[0], out.id, out.name);
    _known[out.id] = out.name;
    toast(row == null ? '${out.name} added' : 'Saved');
    _loadRows();
    _loadOffered();
    after?.call();
  }

  Future<void> _loadRows() async {
    final segs = _segs, d = segs.length, seq = ++_seq;
    if (d >= 5) return;
    try {
      final items = d == 0 ? await api.curriculums() : await api.children(curriculumLevels[d - 1], segs[d - 1], curriculumLevels[d]);
      for (final r in items) {
        rememberPlace(levelScopes[d], r.str('id'), r.str('name'));
        _known[r.str('id')] = r.str('name');
      }
      if (mounted && seq == _seq) {
        setState(() {
          _rows = items;
          _rowsError = null;
        });
      }
    } catch (e) {
      if (mounted && seq == _seq) setState(() => _rowsError = e);
    }
  }

  Future<void> _loadCurrent() async {
    final segs = _segs, d = segs.length;
    if (d == 0) return;
    final key = segs.join('/');
    try {
      final node = await api.node(curriculumLevels[d - 1], segs[d - 1]);
      for (final p in node.list('path')) {
        if (p.s('name') != null) _known[p.str('object')] = p.str('name');
      }
      if (mounted && _segs.join('/') == key) {
        setState(() {
          _current = node;
          _currentError = null;
        });
      }
    } catch (e) {
      if (mounted && _segs.join('/') == key) setState(() => _currentError = e);
    }
  }

  /// Names of the nodes in the path (from the node's own path, named even above where the caller may view).
  List<String>? get _names {
    if (_here == null && !_segs.every(_known.containsKey)) return null;
    return [for (final id in _segs) _known[id] ?? '…'];
  }

  String get _title => _depth == 0 ? 'Curriculum' : _here?.s('name') ?? _names?[_depth - 1] ?? '…';

  bool get _canCreate {
    final l = _childLevel;
    if (l == null) return false;
    return _depth == 0 ? session.can(l, 'create') : session.can(l, l == 'lessons' ? 'draft' : 'create', _chain);
  }

  Future<void> _add() async {
    final l = _childLevel!;
    final segs = _segs, d = segs.length;
    if (l == 'curriculums') return _curriculumForm();
    if (l == 'subjects') {
      final ok = await openSubjectForm(context, grade: segs[d - 1], inside: _title, chain: _chain);
      if (ok == true) _loadRows();
      return;
    }
    await openForm(
      context,
      title: 'Add a ${levelSingular[l]}',
      intro: d > 0 ? 'Inside $_title.' : null,
      submit: 'Add',
      fields: _fieldsFor(l),
      onSubmit: (v) async {
        final parent = d > 0 ? (level: curriculumLevels[d - 1], id: segs[d - 1]) : null;
        final r = await api.createNode(l, parent, _bodyOf(l, v));
        toast('${r.str('name')} added');
        _loadRows();
      },
    );
  }

  Future<void> _edit(String l, Json r, VoidCallback after) => l == 'curriculums'
      ? _curriculumForm(r, after)
      : l == 'subjects'
      ? _editSubject(r, after)
      : openForm(
          context,
          title: 'Edit ${levelSingular[l]}',
          submit: 'Update',
          fields: _fieldsFor(l, r),
          onSubmit: (v) async {
            await api.updateNode(l, r.str('id'), _bodyOf(l, v, edit: true));
            rememberPlace(levelScopes[curriculumLevels.indexOf(l)], r.str('id'), v.text('name') ?? '');
            _known[r.str('id')] = v.text('name') ?? '';
            toast('Saved');
            after();
          },
        );

  Future<void> _editSubject(Json r, VoidCallback after) async {
    // The subject's own chain, so its papers and scale permissions apply (from a list row or its own page).
    final at = _segs.indexOf(r.str('id'));
    final chain = [..._chain.take(at >= 0 ? at : _depth), (scope: levelScopes[2], object: r.str('id'))];
    final ok = await openSubjectForm(context, grade: r.str('grade'), inside: '', subject: r, chain: chain);
    if (ok != true) return;
    _known[r.str('id')] = r.str('name');
    after();
    _papersKey.currentState?.reload();
    _gradingKey.currentState?.reload();
  }

  Future<void> _retire(Json r, VoidCallback after) => confirmAction(
    context,
    title: 'Retire ${r.str('name')}?',
    body: 'Schools stop getting it. Its versions, questions and history are kept, and it can be found again here.',
    action: 'Retire',
    run: () async {
      await api.retireLesson(r.str('id'));
      toast('Lesson retired');
      after();
    },
  );

  /// Deletes a node for good. Asks the server what goes with it first, lists that, and
  /// asks for the name to be typed when anything inside (or a lesson) would be lost.
  Future<void> _delete(String l, Json r, VoidCallback after) async {
    final name = r.str('name'), one = levelSingular[l]!, lesson = l == 'lessons';
    final inside = await loadFirst(context, () => api.nodeContents(l, r.str('id')));
    if (inside == null || !mounted) return;
    if (inside['blocked'] == true) {
      final canRetire = lesson && session.can('lessons', 'retire', _chain) && r.i('status') != 3;
      final unchecked = deleteUnchecked(inside);
      await confirmAction(
        context,
        title: unchecked ? '$name can\'t be deleted right now' : '$name can\'t be deleted',
        body: deleteRefusal(l, inside),
        action: canRetire && !unchecked ? 'Retire' : 'Close',
        danger: canRetire && !unchecked,
        run: () async {
          if (canRetire && !unchecked) {
            await api.retireLesson(r.str('id'));
            toast('Lesson retired');
            after();
          }
        },
      );
      return;
    }
    final lost = deleteContents(l, inside);
    final full = lost.isNotEmpty || lesson;
    await openForm(
      context,
      title: 'Delete $name for good?',
      intro: '${deleteWarning(l, lost, inside)}${full ? ' To confirm, type its name: $name' : ''}',
      fields: full ? [FieldSpec('name', 'Its name', required: true, placeholder: name)] : const [],
      submit: 'Delete',
      danger: true,
      onSubmit: (v) async {
        if (full && (v.text('name') ?? '').trim() != name.trim()) throw 'Type the name exactly as shown to delete it.';
        await api.deleteNode(l, r.str('id'), all: lost.isNotEmpty);
        toast(lesson ? 'Lesson deleted' : '${one[0].toUpperCase()}${one.substring(1)} deleted');
        after();
      },
    );
  }

  Future<void> _move(String l, List<Json> list, int i, int dir) async {
    final a = list[i], b = list[i + dir];
    try {
      // Swap positions; if both share a number, give them distinct ones.
      final pa = a.n('position') ?? i, pb = b.n('position') ?? i + dir;
      final (na, nb) = pa == pb ? (i + dir, i) : (pb, pa);
      await api.updateNode(l, a.str('id'), {'position': na});
      await api.updateNode(l, b.str('id'), {'position': nb});
      _loadRows();
    } catch (e) {
      toastError(e);
    }
  }

  String get _sub {
    final d = _depth;
    if (d == 0) return _rows != null ? '${n(_rows!.length)} curriculums you can see' : 'Loading…';
    if (d == 5) return _names == null ? '' : _names!.sublist(1, 4).join(' · ');
    return _here?.s('description') ?? '${n(_rows?.length ?? 0)} ${curriculumLevels[d]}';
  }

  @override
  Widget build(BuildContext context) {
    return SessionBuilder(
      builder: (context) {
        final d = _depth;
        final cur = _here;
        final curLevel = d > 0 ? curriculumLevels[d - 1] : null;
        final actions = <Widget>[
          if (cur != null && curLevel != null && session.can(curLevel, 'edit', _chain))
            Tip(icon: Icons.edit_outlined, label: 'Edit', onPressed: () => _edit(curLevel, cur, _loadCurrent)),
          if (cur != null && d == 5 && session.can('lessons', 'retire', _chain) && cur.i('status') != 3)
            Tip(icon: Icons.archive_outlined, label: 'Retire', onPressed: () => _retire(cur, _loadCurrent)),
          if (cur != null && curLevel != null && session.can(curLevel, 'delete', _chain))
            Tip(icon: Icons.delete_outline, label: 'Delete', danger: true, onPressed: () => _delete(curLevel, cur, () => context.go(_href(d - 1)))),
          if (_canCreate && !(d >= 1 && d <= 4)) Tip(icon: addIcon(_childLevel), label: 'Add', primary: true, onPressed: _add),
        ];
        return RefreshIndicator(
          onRefresh: () async => _load(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: PageBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Phones at the top level: the app bar already says Curriculum.
                  if (d > 0 || isWide(context))
                    Crumbs(
                      items: [
                        ('Curriculums', d > 0 ? '/curriculum' : null),
                        for (var i = 0; i < d; i++) (i == d - 1 ? _title : _names?[i] ?? '…', i < d - 1 ? _href(i + 1) : null),
                      ],
                    ),
                  const SizedBox(height: 4),
                  PageHead(title: _title, sub: _sub.isEmpty ? null : _sub, actions: actions),
                  if (d == 0) const YourPlaces(),
                  if (d == 1 && cur != null) Offerings(codes: _offered?[cur.str('id')]),
                  if (d >= 1 && d <= 4 && cur != null) ..._nodeTabs(d, cur) else if (d == 5) _lessonDetail() else _list(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Inside a curriculum, grade, subject or topic: tabs "{Children} | Files | Staff" with one + at the
  /// bottom right that adds a child item, uploads a file or adds a person (a speed dial when several are
  /// allowed), as the web. Files and Staff only show to those who may see them.
  List<Widget> _nodeTabs(int d, Json cur) {
    final id = cur.str('id');
    if (_peopleOf != id) {
      _peopleOf = id;
      _people = null;
      _files = null;
      _papers = null;
      _grades = null;
    }
    final chain = _segs.take(d).toList();
    final places = [for (final (i, x) in chain.indexed) (scope: levelScopes[i], object: x)];
    final seePeople = session.can('members', 'view', places);
    final seeFiles = session.can('files', 'view', places);
    final canPerson = seePeople && session.can('members', 'add', places);
    final canUpload = seeFiles && session.can('files', 'upload', places);
    // Exams (Geek, Dec 26): a subject's papers; the grading scale of a curriculum or a subject.
    final seePapers = d == 3 && session.can('formats', 'view', places);
    final seeGrading = (d == 1 || d == 3) && session.can('bands', 'view', places);
    final canPaper = seePapers && session.can('formats', 'add', places);
    final canGrade = seeGrading && (_gradingKey.currentState?.canAdd ?? false);
    final child = curriculumLevels[d];
    final childLabel = child[0].toUpperCase() + child.substring(1);
    final tab = switch (_tab) {
      1 when seeFiles => 1,
      2 when seePeople => 2,
      3 when seePapers => 3,
      4 when seeGrading => 4,
      _ => 0,
    };
    final tabbed = seePeople || seeFiles || seePapers || seeGrading;
    return [
      if (tabbed)
        FilterTabs<int>(
          value: tab,
          options: [
            (0, childLabel, _rows?.length),
            if (seePapers) (3, 'Papers', _papers),
            if (seeGrading) (4, 'Grading', _grades),
            if (seeFiles) (1, 'Files', _files),
            if (seePeople) (2, 'Staff', _people),
          ],
          onChanged: (v) => setState(() => _tab = v),
        ),
      PageFab(
        // One + per tab: it adds what that tab lists (Geek, Dec 21).
        fab: (tab == 2 && !canPerson) || (tab == 1 && !canUpload) || (tab == 0 && !_canCreate) || (tab == 3 && !canPaper) || (tab == 4 && !canGrade)
            ? null
            : SpeedDial(
                fab: true,
                actions: [
                  if (canPerson && tab == 2)
                    (
                      LucideIcons.userPlus,
                      'Add',
                      () {
                        setState(() => _tab = 2);
                        _peopleKey.currentState?.add();
                      },
                    ),
                  if (canUpload && tab == 1)
                    (
                      LucideIcons.filePlus,
                      'Upload',
                      () {
                        setState(() => _tab = 1);
                        WidgetsBinding.instance.addPostFrameCallback((_) => _filesKey.currentState?.upload());
                      },
                    ),
                  if (canPaper && tab == 3) (LucideIcons.filePlus, 'Add', () => _papersKey.currentState?.add()),
                  if (canGrade && tab == 4) (LucideIcons.plus, 'Add', () => _gradingKey.currentState?.add()),
                  if (_canCreate && tab == 0)
                    (
                      addIcon(_childLevel),
                      'Add',
                      () {
                        setState(() => _tab = 0);
                        _add();
                      },
                    ),
                ],
              ),
      ),
      if (tabbed) const SizedBox(height: 12),
      if (seePapers)
        Offstage(
          offstage: tab != 3,
          child: SubjectPapers(
            key: _papersKey,
            subject: id,
            chain: places,
            shown: tab == 3,
            onCount: (n) {
              if (mounted && n != _papers) setState(() => _papers = n);
            },
          ),
        ),
      if (seeGrading)
        Offstage(
          offstage: tab != 4,
          child: GradingScale(
            key: _gradingKey,
            level: curriculumLevels[d - 1],
            id: id,
            chain: places,
            shown: tab == 4,
            onCount: (n) {
              if (mounted) setState(() => _grades = n);
            },
          ),
        ),
      if (seeFiles)
        Offstage(
          offstage: tab != 1,
          child: NodeFiles(
            key: _filesKey,
            scope: levelScopes[d - 1],
            object: id,
            path: chain,
            name: cur.str('name'),
            onCount: (n) {
              if (mounted && n != _files) setState(() => _files = n);
            },
          ),
        ),
      if (seePeople)
        Offstage(
          offstage: tab != 2,
          child: PeopleHere(
            key: _peopleKey,
            scope: levelScopes[d - 1],
            object: id,
            path: chain,
            name: cur.str('name'),
            onCount: (n) {
              if (mounted && n != _people) setState(() => _people = n);
            },
          ),
        ),
      if (tab == 0) _list(),
    ];
  }

  Widget _lessonDetail() {
    if (_currentError != null) return ErrorState(error: _currentError, retry: _loadCurrent);
    final l = _here;
    if (l == null) return const Skeleton(rows: 3);
    return LessonDetail(lesson: l, chain: _chain, args: widget.args, onChanged: _loadCurrent);
  }

  Widget _list() {
    if (_rowsError != null) return ErrorState(error: _rowsError, retry: _loadRows);
    final rows = _rows;
    if (rows == null) return const Skeleton(rows: 5, height: 60);
    final l = _childLevel!;
    if (rows.isEmpty) {
      final empty = EmptyState(
        icon: Icons.menu_book_outlined,
        title: 'No ${curriculumLevels[_depth]} yet',
        body: _canCreate
            ? 'Add the first ${levelSingular[l]}.'
            : _depth == 0
            ? 'You hold no curriculum roles that let you see one.'
            : null,
        action: _canCreate ? Tip(icon: addIcon(l), label: 'Add', primary: true, onPressed: _add) : null,
      );
      // As the web: the list's line under the tabs stays when it is empty.
      return _depth == 0 ? empty : Column(children: [const Divider(), empty]);
    }
    final shown = l == 'lessons' ? filterApproval(rows, _approval) : rows;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (l == 'lessons') approvalFilter(rows, _approval, (v) => setState(() => _approval = v)),
        if (shown.isEmpty)
          const EmptyState(icon: Icons.menu_book_outlined, title: 'No lessons here', body: 'None of the lessons match this filter.')
        else
          Group(children: [for (final r in shown) _row(l, rows, rows.indexOf(r), r)]),
      ],
    );
  }

  Widget _row(String l, List<Json> rows, int i, Json r) {
    final id = r.str('id');
    final rowChain = [..._chain, (scope: levelScopes[_depth], object: id)];
    final reorder = l != 'curriculums' && session.can(l, l == 'lessons' ? 'edit' : 'reorder', _chain);
    final canEdit = session.can(l, 'edit', rowChain);
    final canDelete = session.can(l, 'delete', rowChain);
    final countries = r.strings('countries');
    final sub = switch (l) {
      'curriculums' => [
        r.s('description'),
        r.s('identifier'),
        countries.isNotEmpty ? countries.map(session.countryName).join(', ') : 'Not offered anywhere yet',
      ].whereType<String>().where((s) => s.isNotEmpty).join(' · '),
      'lessons' => r.i('minutes') > 0 ? '${r.i('minutes')} min' : 'No length set',
      'topics' => r.s('description') ?? 'Position ${i + 1}',
      _ => 'Position ${i + 1}',
    };
    void up() => _move(l, rows, i, -1);
    void down() => _move(l, rows, i, 1);
    void edit() => _edit(l, r, _loadRows);
    void remove() => _delete(l, r, _loadRows);

    final trailing = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        if (l == 'lessons') StatusChip(label(contentStatus, r.i('status'))),
        // As the web, phones too: the row's actions as small round buttons.
        if (reorder) ...[
          _SmallTip(icon: Icons.keyboard_arrow_up, label: 'Up', onPressed: i == 0 ? null : up),
          _SmallTip(icon: Icons.keyboard_arrow_down, label: 'Down', onPressed: i == rows.length - 1 ? null : down),
        ],
        if (canEdit) _SmallTip(icon: Icons.edit_outlined, label: 'Edit', onPressed: edit),
        if (canDelete) _SmallTip(icon: Icons.delete_outline, label: 'Delete', onPressed: remove),
        // Phones open the row with a tap, no chevron (as the web).
      ],
    );
    return LineTile(
      onTap: () => context.go('${_href(_depth)}/$id'),
      title: Text(r.str('name')),
      subtitle: l == 'lessons' && r.s('approval') != null
          ? Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [Text(sub), ApprovalChip(r.s('approval'))])
          : Text(sub),
      trailing: trailing,
    );
  }
}

class _SmallTip extends StatelessWidget {
  const _SmallTip({required this.icon, required this.label, this.onPressed});
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  @override
  // The web's small round .ib.
  Widget build(BuildContext context) => Tip(icon: icon, label: label, size: 18, onPressed: onPressed);
}

/// What a delete would remove, below the node itself, as "3 topics", "12 lessons"…
List<String> deleteContents(String level, Json c) {
  final self = curriculumLevels.indexOf(level);
  String plural(int n, String one, [String? many]) => '${n == 1 ? '1' : '$n'} ${n == 1 ? one : many ?? '${one}s'}';
  final parts = <String>[];
  for (final (i, l) in curriculumLevels.indexed) {
    final n = (c[l] as num?)?.toInt() ?? 0;
    final below = i == self ? n - 1 : n;
    if (i >= self && below > 0) parts.add(plural(below, levelSingular[l]!));
  }
  void add(String key, String one, [String? many]) {
    final n = (c[key] as num?)?.toInt() ?? 0;
    if (n > 0) parts.add(plural(n, one, many));
  }

  add('questions', 'question');
  add('versions', 'saved version');
  add('reviews', 'review');
  add('media', 'picture or video', 'pictures and videos');
  add('files', 'file');
  add('members', 'person\'s place on it', 'people\'s places on it');
  add('roles', 'role given on it', 'roles given on it');
  add('runs', 'AI run');
  return parts;
}

int _count(Object? v) => v is num ? v.toInt() : (v is List ? v.length : 0);
String _plural(int n, String one, [String? many]) => '$n ${n == 1 ? one : many ?? '${one}s'}';

/// Some adopting school couldn't be asked whether it uses the content: the delete is refused for now.
bool deleteUnchecked(Json c) => _count((c['used'] as Map?)?['unchecked']) > 0;

/// Why a delete is refused: what schools or hiring already use (only real use blocks a delete).
String deleteRefusal(String level, Json c) {
  if (deleteUnchecked(c)) return 'Some schools that adopted this curriculum couldn\'t be checked for use. Try again later.';
  final used = (c['used'] as Map?) ?? const {};
  final lessons = [for (final x in (used['lessons'] as List?) ?? const []) (x as Map)['name']?.toString() ?? 'A lesson'];
  final nodes = [for (final x in (used['nodes'] as List?) ?? const []) (x as Map)['name']?.toString() ?? 'A part'];
  final questions = _count(used['questions']), trials = _count(used['trials']);
  if (level == 'lessons') {
    final how = [if (lessons.isNotEmpty || questions > 0) 'schools', if (trials > 0) 'hiring trials'];
    return 'This lesson is used in ${how.isEmpty ? 'schools' : how.join(' and ')}, so it can only be retired. Students\' past marks are kept.';
  }
  final parts = <String>[
    if (nodes.isNotEmpty || lessons.isNotEmpty) 'Used in schools: ${[...nodes, ...lessons].join(', ')}.',
    if (questions > 0 && lessons.isEmpty) '${_plural(questions, 'question')} inside ${questions == 1 ? 'is' : 'are'} used in schools.',
    if (trials > 0) '${_plural(trials, 'hiring trial')} ${trials == 1 ? 'uses' : 'use'} questions inside.',
  ];
  final end = lessons.isNotEmpty || nodes.isEmpty
      ? 'Retire ${lessons.length == 1 ? 'that lesson' : 'those lessons'} instead; everything else inside can be deleted on its own.'
      : 'Schools build on it, so it stays; anything inside that no school uses can be deleted on its own.';
  return '${parts.join(' ')} $end';
}

String deleteWarning(String level, List<String> lost, [Json c = const {}]) {
  final one = levelSingular[level]!;
  final what = lost.isEmpty ? 'Nothing is inside it.' : 'Everything inside goes with it: ${lost.join(', ')}.';
  final schools = _count(c['schools']), plans = _count(c['plans']), subs = _count(c['subscriptions']);
  final who = [
    if (schools > 0)
      '${_plural(schools, 'school')} that adopted the curriculum lose${schools == 1 ? 's' : ''} it from their syllabus, though none has used it yet.',
    if (plans > 0) '${_plural(plans, 'plan')}${subs > 0 ? ' and ${_plural(subs, 'subscription')}' : ''} lose the deleted grades.',
  ];
  final use = who.isEmpty ? 'No school uses it.' : who.join(' ');
  final retire = level == 'lessons' ? ' If it might be needed again, retire it instead.' : '';
  return 'This removes the $one and cannot be undone. $what $use$retire';
}
