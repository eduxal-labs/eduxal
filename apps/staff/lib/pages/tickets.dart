// Tickets: the support inbox. Users open tickets from the app (WhatsApp later); staff read the thread,
// reply, take or hand over a ticket, move it to another department, and resolve, close or reopen it.
// Billing tickets go to Finance and everything else to Support; ticket permissions are checked on the
// ticket's department (or the platform). Desktop shows the list and the conversation side by side;
// phones open the conversation as its own page.

import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../nav.dart';
import '../labels.dart';
import '../names.dart';
import '../route_args.dart';
import '../session.dart';
import 'schools_kit.dart';
import 'staff_shared.dart' show compactActions;

const _tabs = ['open', 'waiting', 'resolved', 'closed', 'all'];
const _tabStatus = {'open': 0, 'waiting': 1, 'resolved': 2, 'closed': 3, 'all': null};
const _tabLabel = {'open': 'Open', 'waiting': 'Waiting', 'resolved': 'Resolved', 'closed': 'Closed', 'all': 'All'};
const _empty = {
  'open': 'No open tickets',
  'waiting': 'Nothing waiting on users',
  'resolved': 'No resolved tickets',
  'closed': 'No closed tickets',
  'all': 'No tickets',
};

/// Unsent replies, kept per ticket while the app is open.
final _drafts = <String, String>{};

bool get _appVisible => WidgetsBinding.instance.lifecycleState == null || WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

class TicketsPage extends StatefulWidget {
  const TicketsPage({super.key, this.args = const RouteArgs()});
  final RouteArgs args;
  @override
  State<TicketsPage> createState() => _TicketsPageState();
}

class _TicketsPageState extends State<TicketsPage> {
  RouteArgs get a => widget.args;
  String get _tab => _tabs.contains(a.q('status')) ? a.q('status')! : 'open';

  List<Json> _items = [];
  String? _next;
  bool _more = false;

  /// Open and waiting counts; `capped` when there are more than one page of 200.
  ({int open, int waiting, bool capped})? _counts;
  bool _loading = true;
  Object? _error;

  /// Departments seen in answers: the names to filter by when the caller cannot list departments.
  final _seen = <String, String>{};
  int _seq = 0;
  Timer? _poll;

  late final RoutedPanel _panel = RoutedPanel(
    this,
    title: (_) => 'Ticket',
    closeTo: () => withQuery('/tickets', a.query),
    builder: (c, id) => Conversation(id: id, assignee: _assigneeOf(id), onBack: _panel.close, onChanged: () => _load(quiet: true), leave: _panel.leave),
  );

  String _filterKey(RouteArgs x) => '${x.q('status')}|${x.q('kind')}|${x.q('dept')}|${x.q('mine')}|${x.q('q')}';
  String? _assigneeOf(String id) => _items.where((x) => x['id'] == id).map((x) => x.s('staff')).firstOrNull;
  void _rebuild() => mounted ? setState(() {}) : null;

  @override
  void initState() {
    super.initState();
    session.departmentList.addListener(_rebuild);
    _load();
    // Keep the inbox fresh while it is on screen.
    _poll = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_appVisible) _load(quiet: true);
    });
  }

  @override
  void didUpdateWidget(covariant TicketsPage old) {
    super.didUpdateWidget(old);
    if (_filterKey(old.args) != _filterKey(a)) _load();
  }

  @override
  void dispose() {
    _poll?.cancel();
    session.departmentList.removeListener(_rebuild);
    _panel.dispose();
    super.dispose();
  }

  ({int? kind, String? department, bool mine, String? q}) get _f => (
    kind: int.tryParse(a.q('kind') ?? ''),
    department: (a.q('dept') ?? '').isEmpty ? null : a.q('dept'),
    mine: a.q('mine') == '1',
    q: (a.q('q') ?? '').isEmpty ? null : a.q('q'),
  );

  void _remember(List<Json> list) {
    for (final x in list) {
      final d = x.s('department');
      if (d != null) _seen.putIfAbsent(d, () => x.str('department_name'));
    }
  }

  /// The tab's first page (newest activity first), and the open and waiting counts from one answer of
  /// active tickets. Quiet reloads (polling, after a change) keep as many rows as are on screen.
  Future<void> _load({bool quiet = false}) async {
    final f = _f, t = _tab, mine = ++_seq;
    if (!quiet) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    final limit = quiet ? _items.length.clamp(50, 200) : 50;
    try {
      final r = await Future.wait([
        api.tickets(status: _tabStatus[t] ?? 'all', kind: f.kind, department: f.department, mine: f.mine, q: f.q, limit: limit),
        api.tickets(kind: f.kind, department: f.department, mine: f.mine, q: f.q, limit: 200),
      ]);
      if (mine != _seq || !mounted) return;
      final page = r[0].list('items'), active = r[1].list('items');
      _remember(page);
      setState(() {
        _counts = (open: active.where((x) => x.i('status') == 0).length, waiting: active.where((x) => x.i('status') == 1).length, capped: r[1]['next'] != null);
        _items = page;
        _next = r[0].s('next');
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (mine != _seq || !mounted) return;
      setState(() {
        if (!quiet) _error = e;
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    final cursor = _next, mine = _seq, f = _f;
    if (cursor == null || _more) return;
    setState(() => _more = true);
    try {
      final page = await api.tickets(
        status: _tabStatus[_tab] ?? 'all',
        kind: f.kind,
        department: f.department,
        mine: f.mine,
        q: f.q,
        limit: 50,
        before: cursor,
      );
      if (mine != _seq || !mounted) return;
      final items = page.list('items');
      _remember(items);
      final have = {for (final x in _items) x['id']};
      setState(() {
        _items = [..._items, ...items.where((x) => !have.contains(x['id']))];
        _next = page.s('next');
      });
    } catch (e) {
      toastError(e);
    } finally {
      if (mounted) setState(() => _more = false);
    }
  }

  /// Departments whose tickets the caller may list.
  List<(String, String)> get _departments {
    final list = session.departmentList.value;
    if (list.isNotEmpty) {
      return [
        for (final d in list)
          if (session.can('tickets', 'list', session.departmentChain(d.str('id')))) (d.str('id'), d.str('name')),
      ];
    }
    return [for (final e in _seen.entries) (e.key, e.value)];
  }

  String? _tabCount(String t) {
    final c = _counts;
    final v = t == 'open' ? c?.open : (t == 'waiting' ? c?.waiting : null);
    return v == null ? null : '${n(v)}${c!.capped ? '+' : ''}';
  }

  bool get _filtered => [a.q('kind'), a.q('dept'), a.q('mine'), a.q('q')].any((x) => (x ?? '').isNotEmpty);
  void _set(Map<String, String?> changes) => context.go(withQuery('/tickets${a.p('id') == null ? '' : '/${a.p('id')}'}', a.query, changes));
  void _open(String id) => context.go(withQuery('/tickets/$id', a.query));

  // ---------- pieces ----------

  List<Widget> _head(BuildContext context) {
    final depts = _departments;
    return [
      const PageHead(title: 'Tickets', sub: 'Questions and problems users send from the app. Billing goes to Finance, everything else to Support.'),
      FilterTabs<String>(
        value: _tab,
        options: [for (final t in _tabs) (t, _tabLabel[t]!, _tabCount(t))],
        onChanged: (v) => _set({'status': v == 'open' ? null : v}),
      ),
      FilterBar(
        children: [
          SearchField(initial: a.q('q') ?? '', hint: 'Name, phone or school', onSearch: (v) => _set({'q': v})),
          SelectFilter(
            label: 'Kind',
            value: a.q('kind') ?? '',
            options: [
              ('', 'Any kind'),
              for (final k in [0, 1, 2, 3, 4]) ('$k', ticketKind[k]!.$1),
            ],
            onChanged: (v) => _set({'kind': v}),
          ),
          if (depts.length > 1)
            SelectFilter(label: 'Department', value: a.q('dept') ?? '', options: [('', 'Every department'), ...depts], onChanged: (v) => _set({'dept': v})),
          ChoiceChip(
            selected: a.q('mine') == '1',
            onSelected: (_) => _set({'mine': a.q('mine') == '1' ? null : '1'}),
            avatar: Icon(Icons.person_outline, size: 16, color: a.q('mine') == '1' ? Colors.white : Ex.ink),
            label: const Text('Mine'),
            labelStyle: Ex.text(size: 14, weight: FontWeight.w600, color: a.q('mine') == '1' ? Colors.white : Ex.ink),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            tooltip: 'Only tickets assigned to me',
          ),
        ],
      ),
    ];
  }

  List<Widget> _rows(BuildContext context) {
    if (_error != null) return [ErrorState(error: _error, retry: _load)];
    if (_loading) return [const Skeleton(rows: 6, height: 76)];
    if (_items.isEmpty) {
      return [
        EmptyState(
          icon: Icons.inbox_outlined,
          title: _filtered ? 'Nothing matches' : _empty[_tab]!,
          body: _filtered ? 'Try other filters.' : (_tab == 'open' ? 'Nobody is waiting on Eduxal right now.' : null),
        ),
      ];
    }
    final showDept = _departments.length > 1 && (a.q('dept') ?? '').isEmpty;
    return [
      Group(
        children: [
          for (final t in _items)
            _TicketRow(t: t, current: a.p('id') == t.str('id'), showStatus: _tab == 'all', showDept: showDept, onOpen: () => _open(t.str('id'))),
        ],
      ),
      if (_next != null) ShowMore(busy: _more, onPressed: _loadMore),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final id = a.p('id');
    // Phones open the conversation as a page of its own; desktop shows it beside the list.
    _panel.sync(wide ? null : id);
    if (!wide) {
      return PageScroll(
        onRefresh: _load,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [..._head(context), ..._rows(context)]),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 28, 32, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ..._head(context),
          const SizedBox(height: 4),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Ex.paper,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Ex.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 420,
                    child: RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4), children: _rows(context)),
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(
                    child: ColoredBox(
                      color: Ex.white,
                      child: id == null
                          ? const EmptyState(icon: Icons.inbox_outlined, title: 'Pick a ticket', body: 'Its conversation shows here, with a box to reply.')
                          : Conversation(
                              key: ValueKey(id),
                              id: id,
                              assignee: _assigneeOf(id),
                              onBack: () => context.go(trailBack() ?? withQuery('/tickets', a.query)),
                              onChanged: () => _load(quiet: true),
                              leave: (p) => context.go(p),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TicketRow extends StatelessWidget {
  const _TicketRow({required this.t, required this.current, required this.showStatus, required this.showDept, required this.onOpen});
  final Json t;
  final bool current;
  final bool showStatus;
  final bool showDept;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) {
    final who = t.s('user_name') ?? 'Unknown person';
    return LineTile(
      selected: current,
      onTap: onOpen,
      leading: PersonAvatar(id: t.s('user'), name: t.s('user_name') ?? t.str('phone'), size: 38),
      title: Row(
        children: [
          Flexible(
            flex: 0,
            child: Text(
              who,
              overflow: TextOverflow.ellipsis,
              style: Ex.text(size: 15, weight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(t.str('phone'), overflow: TextOverflow.ellipsis, maxLines: 1, style: Ex.mutedSmall),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: dateTime(t.n('updated')),
            child: Text(ago(t.n('updated')), style: Ex.mutedSmall),
          ),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.str('last'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Ex.text(size: 13.5, color: Ex.ink2),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusChip(label(ticketKind, t.n('kind'))),
                    if (showStatus) StatusChip(label(ticketStatus, t.n('status'))),
                    if (t.s('school_name') != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.school_outlined, size: 14, color: Ex.muted),
                          const SizedBox(width: 3),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 160),
                            child: Text(t.str('school_name'), overflow: TextOverflow.ellipsis, style: Ex.mutedSmall),
                          ),
                        ],
                      ),
                    if (showDept) Text(t.str('department_name'), style: Ex.mutedSmall),
                  ],
                ),
              ),
              _Assignee(assigned: t.s('staff') != null, id: t.s('staff'), name: t.s('staff_name'), photo: t.n('staff_photo'), size: 22),
            ],
          ),
        ],
      ),
    );
  }
}

/// The assignee's avatar, or an empty circle when nobody has the ticket.
class _Assignee extends StatelessWidget {
  const _Assignee({required this.assigned, required this.id, required this.name, required this.photo, this.size = 22});
  final bool assigned;
  final String? id;
  final String? name;
  final int? photo;
  final double size;
  @override
  Widget build(BuildContext context) => Tooltip(
    message: !assigned ? 'Unassigned' : 'Assigned to ${name ?? '?'}',
    child: !assigned
        ? Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Ex.line3, style: BorderStyle.solid),
            ),
            child: Icon(Icons.person_outline, size: size * 0.6, color: Ex.faint),
          )
        : PersonAvatar(id: id, name: name ?? '?', photo: photo, size: size),
  );
}

// ---------- conversation ----------

class Conversation extends StatefulWidget {
  const Conversation({super.key, required this.id, this.assignee, required this.onBack, required this.onChanged, required this.leave});
  final String id;
  final String? assignee;
  final VoidCallback onBack;
  final VoidCallback onChanged;

  /// Opens another address (a person or a school), closing the conversation page on phones.
  final void Function(String path) leave;
  @override
  State<Conversation> createState() => _ConversationState();
}

class _ConversationState extends State<Conversation> {
  Json? _t;
  Object? _error;
  bool _busy = false;
  bool _sending = false;
  late final _draft = TextEditingController(text: _drafts[widget.id] ?? '');
  final _focus = FocusNode();
  final _scroll = ScrollController();
  Timer? _poll;
  int _shown = -1;

  String? get _me => session.account?.s('id');

  @override
  void initState() {
    super.initState();
    _draft.addListener(() {
      _drafts[widget.id] = _draft.text;
      setState(() {});
    });
    _refetch();
    _poll = Timer.periodic(const Duration(seconds: 20), (_) {
      if (_appVisible && !_busy) _refetch();
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    _draft.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _refetch() async {
    try {
      final t = await api.ticket(widget.id, assignee: widget.assignee);
      if (!mounted) return;
      setState(() {
        _t = t;
        _error = null;
      });
      _toBottom();
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  /// Newest message in view when the thread loads or grows.
  void _toBottom() {
    final count = _t?.list('messages').length ?? 0;
    if (count == _shown) return;
    _shown = count;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  List<Place> get _chain => session.departmentChain(_t?.str('department') ?? '');

  Future<void> _changed() async {
    widget.onChanged();
    await _refetch();
  }

  /// Runs one change at a time, with errors as toasts.
  Future<void> _act(Future<void> Function() run) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await run();
    } catch (e) {
      toastError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send() async {
    final t = _t, body = _draft.text.trim();
    if (t == null || body.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final r = await api.replyTicket(t.str('id'), body);
      if (!mounted) return;
      setState(() {
        _t = {
          ...t,
          'messages': r['messages'] ?? t['messages'],
          'status': 1,
          'staff': t['staff'] ?? _me,
          'staff_name': t['staff_name'] ?? session.account?['name'],
        };
      });
      _draft.clear();
      _drafts.remove(t.str('id'));
      widget.onChanged();
      _toBottom();
      _refetch();
      _focus.requestFocus();
    } catch (e) {
      toastError(e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _setStatus(Json t, int status, String done) => _act(() async {
    await api.updateTicket(t.str('id'), {'status': status});
    toast(done);
    await _changed();
  });

  Future<void> _close(Json t) => confirmAction(
    context,
    title: 'Close this ticket?',
    body: 'Closed tickets take no more replies, from staff or the user. The user opens a new ticket for anything else. It can be reopened.',
    action: 'Close ticket',
    danger: false,
    run: () async {
      await api.updateTicket(t.str('id'), {'status': 3});
      toast('Ticket closed');
      await _changed();
    },
  );

  Future<void> _assignTo(Json t, String? staff, String done) => _act(() async {
    await api.updateTicket(t.str('id'), {'staff': staff});
    toast(done);
    await _changed();
  });

  /// The assign picker: staff of the ticket's department and its sub-departments, from the ticket itself.
  Future<void> _reassign(Json t) {
    final people = [...t.list('people')];
    final current = t.s('staff');
    if (current != null && !people.any((p) => p['id'] == current)) {
      people.insert(0, {'id': current, 'name': t.s('staff_name') ?? 'Current assignee', 'photo': t['staff_photo'], 'title': 'Not in this department'});
    }
    return openForm(
      context,
      title: 'Assign ticket',
      intro: 'Pick who handles it: staff of ${t.str('department_name')} and the teams under it.',
      submit: 'Assign',
      fields: [
        FieldSpec(
          'staff',
          'Handled by',
          type: FieldType.select,
          value: current ?? '',
          options: [
            ('', 'Nobody (unassigned)'),
            for (final p in people) (p.str('id'), p.str('id') == _me ? '${p.str('name')} (you)' : '${p.str('name')} · ${p.str('title')}'),
          ],
        ),
      ],
      onSubmit: (v) async {
        final staff = v.text('staff');
        if (staff == current) return;
        await api.updateTicket(t.str('id'), {'staff': staff});
        toast(staff != null ? 'Assigned to ${people.where((p) => p['id'] == staff).map((p) => p.str('name')).firstOrNull ?? 'them'}' : 'Ticket unassigned');
        await _changed();
      },
    );
  }

  /// "Support › Tier 2" for a sub-department, so the move list reads as a tree.
  String _routeName(Json t, Json d) {
    final names = [d.str('name')];
    var parent = d.s('parent');
    final all = [...t.list('departments'), ...session.departmentList.value];
    for (var i = 0; parent != null && i < 6; i++) {
      final id = parent;
      final p = all.where((x) => x['id'] == id).firstOrNull;
      if (p == null) break;
      names.insert(0, p.str('name'));
      parent = p.s('parent');
    }
    return names.join(' › ');
  }

  Future<void> _move(Json t) {
    final options = [for (final d in t.list('departments')) (d.str('id'), _routeName(t, d))]..sort((x, y) => x.$2.compareTo(y.$2));
    return openForm(
      context,
      title: 'Move to another department',
      intro:
          'The ticket leaves its current queue and keeps its conversation. Its assignee stays until someone reassigns it. '
          'These are the departments you may route tickets to.',
      submit: 'Move',
      fields: [FieldSpec('department', 'Department', type: FieldType.select, required: true, value: t.str('department'), options: options)],
      onSubmit: (v) async {
        final department = v.text('department');
        if (department == null || department == t.str('department')) return;
        await api.updateTicket(t.str('id'), {'department': department});
        toast('Moved to ${options.where((d) => d.$1 == department).map((d) => d.$2).firstOrNull ?? 'the department'}');
        widget.onChanged();
        // The caller may hold no ticket access in the new department.
        await _refetch();
      },
    );
  }

  // ---------- view ----------

  @override
  Widget build(BuildContext context) {
    if (_error != null && _t == null) return ErrorState(error: _error, retry: _refetch);
    final t = _t;
    if (t == null) return const Padding(padding: EdgeInsets.all(20), child: Skeleton(rows: 5, height: 64));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(t),
        _meta(t),
        const Divider(),
        Expanded(child: _thread(t)),
        _reply(t),
      ],
    );
  }

  Widget _header(Json t) {
    final who = t.s('user_name') ?? 'Unknown person';
    final user = t.s('user');
    final school = t.s('school');
    final status = t.i('status');
    final chain = _chain;
    final isMine = t.s('staff') != null && t.s('staff') == _me;
    final small = FilledButton.styleFrom(
      minimumSize: const Size(0, 32),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: Ex.text(size: 13, weight: FontWeight.w600),
    );
    final smallOutline = OutlinedButton.styleFrom(
      minimumSize: const Size(0, 32),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: Ex.text(size: 13, weight: FontWeight.w600),
    );

    final actions = <Widget>[
      if (session.can('tickets', 'assign', chain)) ...[
        if (!isMine && _me != null)
          Tip(icon: Icons.person_outline, size: 18, label: 'Assign to me', onPressed: _busy ? null : () => _assignTo(t, _me, 'Assigned to you')),
        if (t.list('people').isNotEmpty)
          Tip(icon: Icons.person_add_alt, size: 18, label: 'Assign to someone', onPressed: _busy ? null : () => _reassign(t))
        else if (t.s('staff_name') != null)
          Tip(icon: Icons.person_remove_outlined, size: 18, label: 'Unassign', onPressed: _busy ? null : () => _assignTo(t, null, 'Ticket unassigned')),
        if (t.list('departments').any((d) => d['id'] != t['department']))
          Tip(icon: Icons.apartment_outlined, size: 18, label: 'Move to another department', onPressed: _busy ? null : () => _move(t)),
      ],
      if (status < 3 && session.can('tickets', 'close', chain))
        Tip(icon: Icons.archive_outlined, size: 18, label: 'Close ticket', onPressed: _busy ? null : () => _close(t)),
      if (status < 2 && session.can('tickets', 'close', chain))
        FilledButton.icon(
          style: small,
          onPressed: _busy ? null : () => _setStatus(t, 2, 'Ticket resolved'),
          icon: const Icon(Icons.check, size: 16),
          label: const Text('Resolve'),
        ),
      if (status >= 2 && session.can('tickets', 'reopen', chain))
        OutlinedButton.icon(
          style: smallOutline,
          onPressed: _busy ? null : () => _setStatus(t, 0, 'Ticket reopened'),
          icon: const Icon(Icons.refresh, size: 16),
          label: const Text('Reopen'),
        ),
    ];

    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        user != null && session.canAny('users', 'view')
            ? Tooltip(
                message: 'Open their account',
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: () => widget.leave('/users/$user'),
                    child: Text(who, style: Ex.heading(size: 19), overflow: TextOverflow.ellipsis),
                  ),
                ),
              )
            : Text(who, style: Ex.heading(size: 19), overflow: TextOverflow.ellipsis),
        const SizedBox(height: 3),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () => launchUrl(Uri(scheme: 'tel', path: t.str('phone'))),
                child: Text(t.str('phone'), style: Ex.mutedSmall),
              ),
            ),
            if (school != null) ...[
              Text(' · ', style: Ex.mutedSmall),
              session.canAny('schools', 'view')
                  ? LinkText(t.str('school_name'), style: Ex.text(size: 13), onTap: () => widget.leave('/schools/$school'))
                  : Text(t.str('school_name'), style: Ex.mutedSmall),
            ],
          ],
        ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 16, 8),
      child: isWide(context)
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: title),
                const SizedBox(width: 10),
                Flexible(
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: compactActions(context, actions),
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                title,
                if (actions.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: compactActions(context, actions),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _meta(Json t) {
    final isMine = t.s('staff') != null && t.s('staff') == _me;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 16, 12),
      child: Wrap(
        spacing: 10,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          StatusChip(label(ticketStatus, t.n('status'))),
          StatusChip(label(ticketKind, t.n('kind'))),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.apartment_outlined, size: 14, color: Ex.muted),
              const SizedBox(width: 4),
              Text(t.str('department_name'), style: Ex.text(size: 13)),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Assignee(assigned: t.s('staff_name') != null, id: t.s('staff'), name: t.s('staff_name'), photo: t.n('staff_photo'), size: 20),
              const SizedBox(width: 5),
              Text(t.s('staff_name') == null ? 'Unassigned' : (isMine ? 'You' : t.str('staff_name')), style: Ex.text(size: 13)),
            ],
          ),
          Tooltip(
            message: dateTime(t.n('created')),
            child: Text('Opened ${ago(t.n('created'))}', style: Ex.mutedSmall),
          ),
        ],
      ),
    );
  }

  Widget _thread(Json t) {
    final msgs = t.list('messages');
    final status = t.i('status');
    final user = t.s('user_name') ?? 'the user';
    bool userSide(String? author) => author == null || author == t.s('user');
    String day(int? ms) => ms == null ? '' : date(ms);

    return Container(
      color: Ex.paper,
      child: ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        itemCount: msgs.length + 1,
        itemBuilder: (c, i) {
          if (i == msgs.length) {
            final note = status == 1
                ? 'Waiting on $user. Their reply opens the ticket again.'
                : status == 2
                ? 'Resolved. A reply from $user opens it again.'
                : null;
            return note == null
                ? const SizedBox(height: 4)
                : Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(note, textAlign: TextAlign.center, style: Ex.mutedSmall),
                  );
          }
          final m = msgs[i];
          final newDay = i == 0 || day(msgs[i - 1].n('created')) != day(m.n('created'));
          final mine = !userSide(m.s('author'));
          final who = !mine ? (m.s('author_name') ?? t.str('phone')) : (m.s('author') == _me ? 'You' : (m.s('author_name') ?? 'Staff'));
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (newDay) _DayLine(date(m.n('created'))),
              _Bubble(
                staff: mine,
                body: m.str('body'),
                files: m['files'] != null && m['files'] != false && m['files'] != 0,
                meta: '$who · ${channelName[m.i('channel')] ?? 'Message'} · ',
                time: m.n('created'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _reply(Json t) {
    final chain = _chain;
    Widget closedBox(IconData icon, String text) => Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Ex.paper2,
        border: Border(top: BorderSide(color: Ex.line)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Ex.muted),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: Ex.mutedSmall)),
        ],
      ),
    );
    if (t.i('status') >= 3) {
      return closedBox(Icons.archive_outlined, 'Closed. ${session.can('tickets', 'reopen', chain) ? 'Reopen it to reply.' : 'Nobody can reply to it.'}');
    }
    if (!session.can('tickets', 'reply', chain)) return closedBox(Icons.info_outline, 'You can read this ticket but not reply to it.');

    final user = t.s('user_name') ?? 'the user';
    final mac = defaultTargetPlatform == TargetPlatform.macOS || defaultTargetPlatform == TargetPlatform.iOS;
    final wide = isWide(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: const BoxDecoration(
        color: Ex.white,
        border: Border(top: BorderSide(color: Ex.line)),
      ),
      child: CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.enter, control: true): _send, const SingleActivator(LogicalKeyboardKey.enter, meta: true): _send},
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _draft,
              focusNode: _focus,
              enabled: !_sending,
              minLines: 2,
              maxLines: 6,
              maxLength: 4000,
              keyboardType: TextInputType.multiline,
              decoration: InputDecoration(hintText: 'Reply to $user…', counterText: ''),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: wide
                      ? Text.rich(
                          TextSpan(
                            children: [
                              WidgetSpan(alignment: PlaceholderAlignment.middle, child: _Kbd(mac ? '⌘' : 'Ctrl')),
                              const TextSpan(text: ' '),
                              const WidgetSpan(alignment: PlaceholderAlignment.middle, child: _Kbd('Enter')),
                              TextSpan(text: ' to send · the ticket then waits on the user${t.s('staff') != null ? '' : ' and is assigned to you'}'),
                            ],
                          ),
                          style: Ex.mutedSmall,
                        )
                      : const SizedBox.shrink(),
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    textStyle: Ex.text(size: 13, weight: FontWeight.w600),
                  ),
                  onPressed: _draft.text.trim().isEmpty || _sending ? null : _send,
                  icon: const Icon(Icons.send, size: 16),
                  label: Text(_sending ? 'Sending…' : 'Send'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DayLine extends StatelessWidget {
  const _DayLine(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        decoration: BoxDecoration(color: Ex.paper3, borderRadius: BorderRadius.circular(999)),
        child: Text(
          text,
          style: Ex.text(size: 12, weight: FontWeight.w600, color: Ex.muted),
        ),
      ),
    ),
  );
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.staff, required this.body, required this.files, required this.meta, required this.time});
  final bool staff;
  final String body;
  final bool files;
  final String meta;
  final int? time;
  @override
  Widget build(BuildContext context) {
    final r = const Radius.circular(16);
    return Align(
      alignment: staff ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * (isWide(context) ? 0.42 : 0.8)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(
            crossAxisAlignment: staff ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: staff ? Ex.ink : Ex.white,
                  border: staff ? null : Border.all(color: Ex.line),
                  borderRadius: BorderRadius.only(
                    topLeft: r,
                    topRight: r,
                    bottomLeft: staff ? r : const Radius.circular(6),
                    bottomRight: staff ? const Radius.circular(6) : r,
                  ),
                ),
                child: SelectableText(body, style: Ex.text(size: 14.5, height: 1.45, color: staff ? Colors.white : Ex.ink)),
              ),
              if (files)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.link, size: 13, color: Ex.muted),
                      const SizedBox(width: 4),
                      Flexible(child: Text('Attachments sent; they cannot be opened here yet.', style: Ex.mutedSmall)),
                    ],
                  ),
                ),
              const SizedBox(height: 3),
              Tooltip(
                message: dateTime(time),
                child: Text('$meta${ago(time)}', style: Ex.text(size: 12, color: Ex.muted)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A key cap, as the web's <kbd>.
class _Kbd extends StatelessWidget {
  const _Kbd(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    decoration: BoxDecoration(
      color: Ex.white,
      borderRadius: BorderRadius.circular(6),
      border: const Border(
        top: BorderSide(color: Ex.line3),
        left: BorderSide(color: Ex.line3),
        right: BorderSide(color: Ex.line3),
        bottom: BorderSide(color: Ex.line3, width: 2),
      ),
    ),
    child: Text(
      text,
      style: Ex.text(size: 11.5, weight: FontWeight.w600, color: Ex.muted),
    ),
  );
}
