// Hiring: openings for a department (drafted, published to the careers page, paused, closed), and for
// each opening its pipeline of applications: shortlist, interviews with a panel that fills scorecards,
// marking trials (a real question with planted errors for the candidate to find), and the offer.
// The candidate accepting the offer hires them. Every button is gated on the opening's department chain;
// the API checks everything again.

import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../labels.dart';
import '../names.dart';
import '../route_args.dart';
import '../session.dart';
import 'hiring_app.dart';
import 'blocks.dart';
import 'staff_shared.dart';

/// The stages shown as the pipeline; rejected (5) and withdrawn (6) are listed apart.
const pipeline = [0, 1, 2, 3, 4];

class HiringPage extends StatelessWidget {
  const HiringPage({super.key, this.args = const RouteArgs()});
  final RouteArgs args;
  @override
  Widget build(BuildContext context) {
    final id = args.p('opening');
    if (id == null) return _Openings(args: args);
    return OpeningPage(key: ValueKey(id), id: id, app: args.p('app'));
  }
}

/// "Subject, Grade" of an opening, or ''.
String subjectLine(Json o) => o.s('subject_name') == null ? '' : '${o.str('subject_name')}${o.s('grade_name') != null ? ', ${o.str('grade_name')}' : ''}';

/// The empty option of a curriculum select while picking a subject or lesson.
String treePlaceholder(List<String> levels, int i, List<Json>? rows, bool failed) {
  final l = levelLabel[levels[i]]!;
  if (failed) return 'Could not load';
  if (rows == null) return 'Loading…';
  return rows.isNotEmpty ? '$l…' : 'No ${l.toLowerCase()}s here';
}

/// Departments the caller may open roles in (all known departments when they cannot list them).
List<(String, String)> creatableDepartments(List<(String, String)> seen) {
  final list = session.departmentList.value;
  final all = list.isNotEmpty ? [for (final d in list) (d.str('id'), d.str('name'))] : seen;
  return all.where((d) => session.can('openings', 'create', session.departmentChain(d.$1))).toList();
}

// ---------- openings ----------

class _Openings extends StatefulWidget {
  const _Openings({required this.args});
  final RouteArgs args;
  @override
  State<_Openings> createState() => _OpeningsState();
}

class _OpeningsState extends State<_Openings> {
  late final _items = Fetched(() => api.openings(), start: session.canAny('openings', 'list'));
  late final _search = TextEditingController(text: widget.args.q('q') ?? '');
  Timer? _timer;
  bool _newPending = false;

  RouteArgs get args => widget.args;

  @override
  void dispose() {
    _timer?.cancel();
    _search.dispose();
    _items.dispose();
    super.dispose();
  }

  void _set(String key, String? value) => context.go(withQuery('/hiring', {...args.query, key: value}));

  void _onSearch(String v) {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 250), () {
      if (mounted) _set('q', v.trim().isEmpty ? null : v.trim());
    });
  }

  List<(String, String)> _departments(List<Json> items) {
    final m = <String, String>{for (final o in items) o.str('department'): o.str('department_name')};
    return m.entries.map((e) => (e.key, e.value)).toList()..sort((a, b) => a.$2.compareTo(b.$2));
  }

  Future<void> _create(List<(String, String)> creatable) async {
    final o = await showSheet<Json>(context, (c) => OpeningForm(departments: creatable));
    if (o == null || !mounted) return;
    _items.load(quiet: true);
    context.go('/hiring/${o.str('id')}');
  }

  /// ?new=1 opens the form once the caller may create somewhere.
  void _maybeNew(List<(String, String)> creatable) {
    if (args.q('new') == null) {
      _newPending = false;
      return;
    }
    if (_newPending || creatable.isEmpty) return;
    _newPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.go(withQuery('/hiring', {...args.query, 'new': null}));
      _create(creatable);
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([session, session.departmentList, _items]),
    builder: (context, _) {
      final items = _items.data ?? const <Json>[];
      final departments = _departments(items);
      final creatable = creatableDepartments(departments);
      _maybeNew(creatable);
      return SingleChildScrollView(
        child: PageBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHead(
                title: 'Hiring',
                sub: 'Openings on the careers page and the people applying to them. Screen, interview, set a marking trial, then make an offer.',
                actions: [if (creatable.isNotEmpty) Tip(icon: LucideIcons.plus, label: 'New opening', primary: true, onPressed: () => _create(creatable))],
              ),
              if (!session.canAny('openings', 'list'))
                const EmptyState(
                  icon: Icons.person_search_outlined,
                  title: 'No openings access',
                  body: 'You can see applications but not the openings list. Ask an Admin for the Recruiter role on a department.',
                )
              else
                ..._list(items, departments, creatable),
            ],
          ),
        ),
      );
    },
  );

  List<Widget> _list(List<Json> items, List<(String, String)> departments, List<(String, String)> creatable) {
    final dept = args.q('dept');
    final status = args.q('status');
    final q = (args.q('q') ?? '').toLowerCase();
    final inDept = items.where((o) => dept == null || o.str('department') == dept).toList();
    final shown = inDept
        .where(
          (o) =>
              (status == null || o.i('status') == int.tryParse(status)) &&
              (q.isEmpty || o.str('title').toLowerCase().contains(q) || o.str('subject_name').toLowerCase().contains(q)),
        )
        .toList();
    int? count(int s) {
      final c = inDept.where((o) => o.i('status') == s).length;
      return c == 0 ? null : c;
    }

    final filtered = status != null || dept != null || q.isNotEmpty;
    final wide = isWide(context);
    final search = TextField(
      controller: _search,
      onChanged: _onSearch,
      textInputAction: TextInputAction.search,
      decoration: searchDecoration('Title or subject'),
    );
    final deptSelect = departments.length > 1 || dept != null
        ? PlainSelect<String>(
            label: 'Department',
            value: dept ?? '',
            options: [('', 'Every department'), ...departments],
            onChanged: (v) => _set('dept', v.isEmpty ? null : v),
          )
        : null;
    return [
      FilterTabs<String>(
        value: status ?? '',
        options: [('', 'All', null), ('1', 'Open', count(1)), ('0', 'Draft', count(0)), ('2', 'Paused', null), ('3', 'Closed', null)],
        onChanged: (v) => _set('status', v.isEmpty ? null : v),
      ),
      const SizedBox(height: 18),
      if (wide)
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: search),
              ),
            ),
            if (deptSelect != null) ...[const SizedBox(width: 10), deptSelect],
          ],
        )
      else ...[
        search,
        if (deptSelect != null) ...[const SizedBox(height: 10), deptSelect],
      ],
      const SizedBox(height: 18),
      FetchedView<List<Json>>(
        fetched: _items,
        rows: 5,
        height: 68,
        builder: (c, _) {
          if (shown.isEmpty) {
            return EmptyState(
              icon: Icons.person_search_outlined,
              title: filtered ? 'No openings match' : 'No openings yet',
              body: filtered ? 'Try other filters.' : (creatable.isNotEmpty ? 'Draft one with the + button, then publish it to the careers page.' : null),
            );
          }
          return Group(children: [for (final o in shown) _row(o, wide)]);
        },
      ),
    ];
  }

  Widget _row(Json o, bool wide) {
    final st = o.i('status');
    final closes = o.n('closes');
    final sub = [
      o.str('department_name'),
      if (subjectLine(o).isNotEmpty) subjectLine(o),
      if (closes != null && closes > 0) '${closes < DateTime.now().millisecondsSinceEpoch ? 'closed' : 'closes'} ${date(closes)}',
    ].join(' · ');
    final applicants = _Num(n(o.i('applicants')), o.i('applicants') == 1 ? 'applicant' : 'applicants');
    final hired = _Num('${n(o.i('hired'))}/${n(o.i('seats'))}', 'hired');
    // As the web on a phone: the counts and the status drop to a line of their own under the title.
    return LineTile(
      onTap: () => context.go('/hiring/${o.str('id')}'),
      leading: RowIcon(LucideIcons.userPlus, tone: st == 1 ? Tone.ok : (st == 2 ? Tone.wait : Tone.info)),
      title: Text(o.str('title')),
      subtitle: wide
          ? Text(sub)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(sub),
                const SizedBox(height: 8),
                Row(children: [applicants, const SizedBox(width: 14), hired, const Spacer(), StatusChip(label(openingStatus, st))]),
              ],
            ),
      trailing: !wide
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (wide) ...[
                  Tooltip(message: 'Applicants still in the running', child: applicants),
                  const SizedBox(width: 16),
                  Tooltip(message: 'Hired of seats', child: hired),
                  const SizedBox(width: 16),
                ],
                StatusChip(label(openingStatus, st)),
                if (wide)
                  const Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Icon(Icons.chevron_right, size: 20, color: Ex.faint),
                  ),
              ],
            ),
    );
  }
}

class _Num extends StatelessWidget {
  const _Num(this.value, this.label);
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: value,
          style: Ex.text(size: 14, weight: FontWeight.w700),
        ),
        TextSpan(text: ' $label', style: Ex.mutedSmall),
      ],
    ),
  );
}

// ---------- opening form ----------

/// Drafts an opening, or edits one. Pops with the saved opening.
class OpeningForm extends StatefulWidget {
  const OpeningForm({super.key, this.opening, this.departments = const []});
  final Json? opening;
  final List<(String, String)> departments;
  @override
  State<OpeningForm> createState() => _OpeningFormState();
}

class _OpeningFormState extends State<OpeningForm> with SheetForm {
  late final Json? o = widget.opening;
  late final _title = TextEditingController(text: o?.str('title') ?? '');
  late final _description = TextEditingController(text: o?.str('description') ?? '');
  late final _seats = TextEditingController(text: '${o?.i('seats') ?? 1}');
  late String _department = o?.str('department') ?? (widget.departments.length == 1 ? widget.departments.first.$1 : '');
  late int? _closes = (o?.n('closes') ?? 0) > 0 ? _startOfDay(o!.i('closes')) : null;

  /// Editing keeps the subject until it is changed; `_subject` is then the pick (null: none).
  late bool _subjectChanged = o == null;
  ({String id, String name})? _subject;
  late bool _picking = o?.s('subject') == null;
  static const _subjectLevels = ['curriculums', 'grades', 'subjects'];

  static int _startOfDay(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    return DateTime(d.year, d.month, d.day).millisecondsSinceEpoch;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _seats.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final s = int.tryParse(_seats.text.trim());
    final title = _title.text.trim(), description = _description.text.trim();
    if (title.isEmpty) return fail('Give the opening a title');
    if (description.isEmpty) return fail('Describe the role');
    if (o == null && _department.isEmpty) return fail('Pick a department');
    if (s == null || s < 1 || s > 1000) return fail('Seats is a whole number from 1 to 1000');
    // The end of the chosen day.
    final closesAt = _closes == null ? null : _closes! + day - 1;
    if (closesAt != null && closesAt < DateTime.now().millisecondsSinceEpoch) return fail('The closing date has passed');
    await run(() async {
      Json r;
      final o = this.o;
      if (o != null) {
        final b = <String, Object?>{};
        if (title != o.str('title')) b['title'] = title;
        if (description != o.str('description')) b['description'] = description;
        if (s != o.i('seats')) b['seats'] = s;
        final before = (o.n('closes') ?? 0) > 0 ? _startOfDay(o.i('closes')) : null;
        if (_closes != before) b['closes'] = closesAt;
        if (_subjectChanged && _subject?.id != o.s('subject')) b['subject'] = _subject?.id;
        r = b.isEmpty ? o : {...o, ...await api.updateOpening(o.str('id'), b)};
        toast('Opening saved');
      } else {
        r = await api.createOpening({
          'title': title,
          'description': description,
          'department': _department,
          'seats': s,
          'subject': ?_subject?.id,
          'closes': ?closesAt,
        });
        toast('Opening drafted. Publish it to take applications.');
      }
      if (mounted) Navigator.of(context).pop(r);
    });
  }

  @override
  Widget build(BuildContext context) {
    final o = this.o;
    return FormFrame(
      title: o != null ? 'Edit opening' : 'New opening',
      intro: o == null ? 'Starts as a draft. Nobody sees it until you publish it to the careers page.' : null,
      error: error,
      busy: busy,
      submit: o != null ? 'Save' : 'Save draft',
      onSubmit: _submit,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const FieldLabel('Title'),
            TextField(
              controller: _title,
              maxLength: 120,
              autofocus: isWide(context),
              decoration: const InputDecoration(hintText: 'Mathematics reviewer, Grade 7', counterText: ''),
            ),
          ],
        ),
        if (o == null)
          SelectBox<String>(
            label: 'Department',
            hint: 'Whoever accepts the offer joins this department.',
            value: _department,
            options: [('', 'Pick a department…'), ...widget.departments],
            onChanged: (v) => setState(() => _department = v),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const FieldLabel('Description'),
            TextField(
              controller: _description,
              maxLength: 8000,
              minLines: 5,
              maxLines: 10,
              keyboardType: TextInputType.multiline,
              decoration: const InputDecoration(hintText: 'What the role does, who it suits, how it is paid.', counterText: ''),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const FieldLabel('Subject', optional: true),
            if (!_picking)
              _PickedSubject(
                name: _subjectChanged ? (_subject?.name ?? '') : subjectLine(o ?? const {}),
                onChange: () => setState(() => _picking = true),
                onClear: () => setState(() {
                  _subjectChanged = true;
                  _subject = null;
                  _picking = true;
                }),
              )
            else if (!session.canAny('curriculums', 'view'))
              const Hint('You need access to the curriculum to pick a subject.')
            else ...[
              NodeCascade(
                levels: _subjectLevels,
                placeholder: (i, rows, failed) => treePlaceholder(_subjectLevels, i, rows, failed),
                onChanged: (p) => setState(() {
                  _subjectChanged = true;
                  final last = p.last;
                  _subject = last == null ? null : (id: last.str('id'), name: p.whereType<Json>().map((x) => x.str('name')).join(' › '));
                }),
              ),
              const Hint('For subject roles such as reviewers. Leave it empty for others.'),
            ],
          ],
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const FieldLabel('Seats'),
                  TextField(controller: _seats, keyboardType: TextInputType.number),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FieldInput(
                spec: const FieldSpec('closes', 'Closes', type: FieldType.date),
                value: _closes,
                onChanged: (v) => setState(() => _closes = v as int?),
              ),
            ),
          ],
        ),
        const Hint('Filling the last seat closes the opening.'),
      ],
    );
  }
}

class _PickedSubject extends StatelessWidget {
  const _PickedSubject({required this.name, required this.onChange, required this.onClear});
  final String name;
  final VoidCallback onChange;
  final VoidCallback onClear;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
    decoration: BoxDecoration(
      border: Border.all(color: Ex.line3),
      borderRadius: BorderRadius.circular(12),
      color: Ex.white,
    ),
    child: Row(
      children: [
        const RowIcon(Icons.menu_book_outlined, size: 30),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            name,
            style: Ex.text(size: 14, weight: FontWeight.w600),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Tip(icon: Icons.edit_outlined, label: 'Pick another subject', size: 18, onPressed: onChange),
        const SizedBox(width: 6),
        Tip(icon: Icons.close, label: 'No subject', size: 18, onPressed: onClear),
      ],
    ),
  );
}

// ---------- one opening: its pipeline ----------

class OpeningPage extends StatefulWidget {
  const OpeningPage({super.key, required this.id, this.app});
  final String id;
  final String? app;
  @override
  State<OpeningPage> createState() => _OpeningPageState();
}

class _OpeningPageState extends State<OpeningPage> {
  late final _panel = RoutePanel(this);
  late final _opening = Fetched(() => api.opening(widget.id));
  late final _apps = Fetched(() => api.applications(opening: widget.id), start: session.canAny('applications', 'list'));
  int? _stageTab;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant OpeningPage old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _panel.dispose();
    _opening.dispose();
    _apps.dispose();
    super.dispose();
  }

  void _sync() => _panel.show(
    widget.app,
    title: 'Application',
    wide: true,
    body: (id) => ApplicationPanel(id: id, opening: _opening, onChanged: _refresh, onLeave: _panel.close),
    closeTo: () => '/hiring/${widget.id}',
  );

  void _refresh() {
    _opening.load(quiet: true);
    _apps.load(quiet: true);
  }

  void _openApp(String id) => context.go('/hiring/${widget.id}/$id');

  int _stageCount(Json o, int s) => o.list('stages').where((x) => x.i('stage') == s).map((x) => x.i('n')).firstOrNull ?? 0;

  Future<void> _move(Json o, String move, String text) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final r = await api.moveOpening(o.str('id'), move);
      _opening.set({...o, ...r});
      toast(text);
    } catch (e) {
      toastError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _close(Json o) async {
    Json? r;
    final ok = await confirmAction(
      context,
      title: 'Close “${o.str('title')}”?',
      body: 'It leaves the careers page and takes no more applications. People already applying stay in the pipeline. A closed opening cannot be opened again.',
      action: 'Close opening',
      run: () async => r = await api.moveOpening(o.str('id'), 'close'),
    );
    if (!ok) return;
    _opening.set({...o, ...?r});
    toast('Opening closed');
  }

  Future<void> _edit(Json o) async {
    final r = await showSheet<Json>(context, (c) => OpeningForm(opening: o));
    if (r != null) _opening.set({...o, ...r});
  }

  Widget get _back => Align(
    alignment: Alignment.centerLeft,
    child: InkWell(
      onTap: () => context.go('/hiring'),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(LucideIcons.chevronLeft, size: 16, color: Ex.muted),
          const SizedBox(width: 4),
          Text(
            'Openings',
            style: Ex.text(size: 13, weight: FontWeight.w600, color: Ex.muted),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _back,
          const SizedBox(height: 10),
          FetchedView<Json>(
            fetched: _opening,
            rows: 4,
            height: 72,
            builder: (c, o) => ListenableBuilder(listenable: Listenable.merge([session, _apps]), builder: (c, _) => _body(o)),
          ),
        ],
      ),
    ),
  );

  Widget _body(Json o) {
    final chain = session.departmentChain(o.str('department'));
    final st = o.i('status');
    final wide = isWide(context);
    final closes = o.n('closes');
    final actions = [
      if (st < 3 && session.can('openings', 'edit', chain)) Tip(icon: LucideIcons.pencil, label: 'Edit opening', onPressed: _busy ? null : () => _edit(o)),
      if (st == 1 && session.can('openings', 'publish', chain))
        Tip(icon: LucideIcons.pause, label: 'Pause: stop taking applications for now', onPressed: _busy ? null : () => _move(o, 'pause', 'Opening paused')),
      if (st < 3 && session.can('openings', 'close', chain))
        Tip(icon: LucideIcons.archive, label: 'Close opening', danger: true, onPressed: _busy ? null : () => _close(o)),
      if ((st == 0 || st == 2) && session.can('openings', 'publish', chain))
        FilledButton.icon(
          onPressed: _busy ? null : () => _move(o, 'publish', st == 0 ? 'Published to the careers page' : 'Taking applications again'),
          icon: const Icon(LucideIcons.send, size: 16),
          label: Text(st == 0 ? 'Publish' : 'Resume'),
        ),
    ];
    final head = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          o.str('title'),
          style: Ex.heading(size: wide ? 30 : 26, weight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${[o.str('department_name'), if (subjectLine(o).isNotEmpty) subjectLine(o)].join(' · ')} · ',
              style: Ex.text(size: 15, color: Ex.muted, height: 1.5),
            ),
            StatusChip(label(openingStatus, st)),
          ],
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // As the web: the buttons sit right of the title, level with its top on phones.
        Row(
          crossAxisAlignment: wide ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Expanded(child: head),
            if (actions.isNotEmpty) ...[const SizedBox(width: 12), Wrap(spacing: 8, runSpacing: 8, children: actions)],
          ],
        ),
        const SizedBox(height: 14),
        FactGrid(wide: true, [
          ('Seats', Text('${n(o.i('hired'))} of ${n(o.i('seats'))} filled')),
          ('In the running', Text(n(o.i('applicants')))),
          ('Closes', Text(closes != null && closes > 0 ? date(closes) : 'When filled')),
          ('Recruiter', Text(o.s('staff_name') ?? '—')),
        ]),
        const SizedBox(height: 18),
        _Details(
          title: 'Description',
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 4, 0, 8),
              child: SelectableText(o.str('description'), style: Ex.text(size: 14.5, color: Ex.ink2, height: 1.5)),
            ),
          ),
        ),
        if (st == 0) ...[
          const SizedBox(height: 10),
          const Hint('A draft. Publish it to show it on the careers page and take applications.', icon: LucideIcons.info),
        ],
        const SizedBox(height: 18),
        if (!session.canAny('applications', 'list'))
          EmptyState(
            icon: LucideIcons.users,
            title: 'You cannot see applications',
            body: 'Ask for the applications list permission on ${o.str('department_name')}.',
          )
        else
          FetchedView<List<Json>>(fetched: _apps, rows: 3, height: 80, builder: (c, apps) => _pipeline(o, apps)),
      ],
    );
  }

  Widget _pipeline(Json o, List<Json> apps) {
    List<Json> byStage(int s) => apps.where((a) => a.i('stage') == s).toList();
    final out = [...byStage(5), ...byStage(6)];
    // Phones open on the first stage that has someone in it.
    _stageTab ??= pipeline.where((s) => _stageCount(o, s) > 0).firstOrNull ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isWide(context))
          _Board(columns: [for (final s in pipeline) (stageStatus[s]!.$1, _stageCount(o, s), byStage(s))], current: widget.app, onOpen: _openApp)
        else ...[
          FilterTabs<int>(
            value: _stageTab!,
            options: [for (final s in pipeline) (s, stageStatus[s]!.$1, n(_stageCount(o, s)))],
            onChanged: (s) => setState(() => _stageTab = s),
          ),
          const SizedBox(height: 18),
          if (byStage(_stageTab!).isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text('Nobody at this stage.', style: Ex.text(size: 15, color: Ex.muted)),
            )
          else ...[
            const Divider(height: 1, color: Ex.line),
            for (final a in byStage(_stageTab!)) AppTile(a: a, current: widget.app == a.str('id'), inList: true, onOpen: () => _openApp(a.str('id'))),
          ],
        ],
        if (_stageCount(o, 5) + _stageCount(o, 6) > 0) ...[
          const SizedBox(height: 22),
          _Details(
            title: 'Rejected ${n(_stageCount(o, 5))} · Withdrawn ${n(_stageCount(o, 6))}',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Divider(height: 1, color: Ex.line),
                for (final a in out) AppTile(a: a, current: widget.app == a.str('id'), showStage: true, inList: true, onOpen: () => _openApp(a.str('id'))),
              ],
            ),
          ),
        ],
        if (apps.isEmpty) ...[
          const SizedBox(height: 18),
          EmptyState(
            icon: LucideIcons.users,
            title: 'No applications yet',
            body: o.i('status') == 1 ? 'People apply from the careers page and the Eduxal app.' : 'Publish the opening to take applications.',
          ),
        ],
      ],
    );
  }
}

/// The web's `details` element: a hairline, then a summary line with a disclosure triangle; the body shows when open.
class _Details extends StatefulWidget {
  const _Details({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  State<_Details> createState() => _DetailsState();
}

class _DetailsState extends State<_Details> {
  bool _open = false;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.only(top: 8),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: Ex.line2)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [Text(widget.title, style: Ex.text(size: 14, weight: FontWeight.w600))],
            ),
          ),
        ),
        if (_open) widget.child,
      ],
    ),
  );
}

/// The pipeline as columns, one per stage (desktop).
class _Board extends StatelessWidget {
  const _Board({required this.columns, required this.current, required this.onOpen});
  final List<(String, int, List<Json>)> columns;
  final String? current;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const minCol = 190.0;
      const gap = 12.0;
      final fits = box.maxWidth >= minCol * columns.length + gap * (columns.length - 1);
      Widget column((String, int, List<Json>) c) => Container(
        constraints: const BoxConstraints(minHeight: 180),
        decoration: BoxDecoration(
          color: Ex.paper2,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Ex.line2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(c.$1, style: Ex.text(size: 13.5, weight: FontWeight.w700)),
                  ),
                  Text(
                    n(c.$2),
                    style: Ex.text(size: 13.5, weight: FontWeight.w700, color: Ex.muted),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
              child: c.$3.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      child: Center(
                        child: Text('—', style: Ex.text(size: 15, color: Ex.faint)),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (i, a) in c.$3.indexed) ...[
                          if (i > 0) const SizedBox(height: 8),
                          AppTile(a: a, current: current == a.str('id'), onOpen: () => onOpen(a.str('id'))),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      );
      final cols = [
        for (final (i, c) in columns.indexed) ...[
          if (i > 0) const SizedBox(width: gap),
          fits ? Expanded(child: column(c)) : SizedBox(width: minCol, child: column(c)),
        ],
      ];
      final row = IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: cols),
      );
      return fits ? row : SingleChildScrollView(scrollDirection: Axis.horizontal, child: row);
    },
  );
}

/// One application in the pipeline: a white card with the avatar, name, phone and when they applied.
/// In a list ([inList], as the web's `.list .hire-card`) it is a plain row with a line under it.
class AppTile extends StatelessWidget {
  const AppTile({super.key, required this.a, required this.current, required this.onOpen, this.showStage = false, this.inList = false});
  final Json a;
  final bool current;
  final bool showStage;
  final bool inList;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) => Material(
    color: inList ? Colors.transparent : Ex.white,
    shape: inList
        ? Border(bottom: BorderSide(color: current ? Ex.line3 : Ex.line2))
        : RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: current ? Ex.line3 : Ex.line2),
          ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onOpen,
      hoverColor: inList ? Ex.white : null,
      child: Container(
        decoration: current
            ? const BoxDecoration(
                border: Border(left: BorderSide(color: Ex.teal, width: 3)),
              )
            : null,
        padding: EdgeInsets.fromLTRB(current ? 7 : 10, 10, 10, 10),
        child: Row(
          crossAxisAlignment: inList ? CrossAxisAlignment.center : CrossAxisAlignment.start,
          children: [
            PersonAvatar(name: a.str('user_name'), id: a.s('user'), photo: a.n('photo'), size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    a.str('user_name'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Ex.text(size: 15, weight: FontWeight.w600, height: 1.3),
                  ),
                  Text(a.str('phone'), maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.mutedSmall.copyWith(height: 1.35)),
                  Tooltip(
                    message: dateTime(a.n('created')),
                    child: Text('Applied ${ago(a.n('created'))}', style: Ex.mutedSmall.copyWith(height: 1.35)),
                  ),
                ],
              ),
            ),
            if (showStage) ...[const SizedBox(width: 8), StatusChip(label(stageStatus, a.n('stage')))],
          ],
        ),
      ),
    ),
  );
}
