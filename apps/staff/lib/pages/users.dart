// Users: find anyone by name, phone or email; see their schools and devices; sign them
// out everywhere; suspend them and resolve suspensions (?tab=suspensions).

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import 'account.dart';
import '../labels.dart';
import '../names.dart';
import '../route_args.dart';
import '../session.dart';
import 'schools_kit.dart';

class UsersPage extends StatefulWidget {
  const UsersPage({super.key, this.args = const RouteArgs()});
  final RouteArgs args;
  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  RouteArgs get a => widget.args;

  /// Bumped after a change in the panel, so the lists reload.
  int _version = 0;

  late final RoutedPanel _panel = RoutedPanel(
    this,
    title: (_) => 'Person details',
    closeTo: () => withQuery('/users', a.query),
    builder: (c, id) => UserDetail(id: id, onChanged: () => mounted ? setState(() => _version++) : null, leave: _panel.leave),
  );

  @override
  void dispose() {
    _panel.dispose();
    super.dispose();
  }

  bool get _suspensionsTab => a.q('tab') == 'suspensions' || !session.canAny('users', 'search');
  void _open(String id) => context.go(withQuery('/users/$id', a.query));
  void _set(Map<String, String?> changes) => context.go(withQuery('/users', a.query, changes));

  /// Creates an invited account; signing in with that phone activates it.
  Future<void> _invite() async {
    Json? user;
    final ok = await openForm(
      context,
      title: 'Invite someone',
      intro: 'They get an Eduxal account that becomes active the first time they sign in with this phone number.',
      submit: 'Invite',
      fields: const [
        FieldSpec('name', 'Name', required: true, max: 100),
        FieldSpec('phone', 'Phone', type: FieldType.tel, required: true, hint: 'With the country code, e.g. +254 712 345 678'),
        FieldSpec('email', 'Email (optional)', type: FieldType.email, max: 200),
      ],
      onSubmit: (v) async {
        final phone = v.text('phone')!.replaceAll(RegExp(r'[\s()-]'), '');
        if (!RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(phone)) throw ApiError(400, 'bad_phone', 'Enter the phone number with its country code, starting with +.');
        user = await api.inviteUser(phone: phone, name: v.text('name')!, email: v.text('email'));
      },
    );
    if (!ok || !mounted || user == null) return;
    toast(user!.b('notified') ? 'Invited. They got a WhatsApp message.' : 'Invited. Tell them to sign in with this number.');
    setState(() => _version++);
    if (user!.s('id') != null) _open(user!.str('id'));
  }

  @override
  Widget build(BuildContext context) {
    _panel.sync(session.canAny('users', 'view') ? a.p('id') : null);
    final head = [
      PageHead(
        title: 'Users',
        sub: 'Everyone with an Eduxal account. Support sees contact details only; learner records stay inside each school.',
        actions: [
          if (session.can('users', 'invite'))
            FilledButton.icon(onPressed: _invite, icon: const Icon(Icons.person_add_alt_1_outlined, size: 18), label: const Text('Invite')),
        ],
      ),
      if (session.canAny('users', 'search') && session.canAny('suspensions', 'list'))
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: FilterTabs<String>(
            value: _suspensionsTab ? 'suspensions' : 'people',
            options: const [('people', 'People', null), ('suspensions', 'Suspensions', null)],
            onChanged: (v) => _set({'tab': v == 'people' ? null : v}),
          ),
        ),
    ];
    return _suspensionsTab
        ? _SuspensionList(head: head, open: _open, version: _version)
        : _PeopleList(head: head, args: a, open: _open, set: _set, version: _version);
  }
}

// ---------- people ----------

class _PeopleList extends StatefulWidget {
  const _PeopleList({required this.head, required this.args, required this.open, required this.set, required this.version});
  final List<Widget> head;
  final RouteArgs args;
  final void Function(String id) open;
  final void Function(Map<String, String?>) set;
  final int version;
  @override
  State<_PeopleList> createState() => _PeopleListState();
}

class _PeopleListState extends State<_PeopleList> {
  RouteArgs get a => widget.args;
  late final Paged _list = Paged(
    (before) => api.users(q: (a.q('q') ?? '').isEmpty ? null : a.q('q'), status: int.tryParse(a.q('status') ?? ''), limit: 50, before: before),
  )..addListener(() => setState(() {}));

  String _filters(RouteArgs x) => '${x.q('q')}|${x.q('status')}';

  @override
  void initState() {
    super.initState();
    _list.load();
  }

  @override
  void didUpdateWidget(covariant _PeopleList old) {
    super.didUpdateWidget(old);
    if (_filters(old.args) != _filters(a)) {
      _list.load();
    } else if (old.version != widget.version) {
      _list.load(quiet: true);
    }
  }

  @override
  void dispose() {
    _list.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return PageScroll(
      onRefresh: _list.load,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...widget.head,
          FilterBar(
            children: [
              SearchField(initial: a.q('q') ?? '', hint: 'Name, phone or email', onSearch: (v) => widget.set({'q': v})),
              SelectFilter(
                label: 'Account status',
                value: a.q('status') ?? '',
                options: [
                  ('', 'Any status'),
                  for (final s in [2, 0, 1, 3, 4]) ('$s', userStatus[s]!.$1),
                ],
                onChanged: (v) => widget.set({'status': v}),
              ),
            ],
          ),
          if (_list.error != null)
            ErrorState(error: _list.error, retry: _list.load)
          else if (_list.loading)
            const Skeleton(rows: 6)
          else if (_list.items.isEmpty)
            EmptyState(icon: Icons.people_outline, title: (a.q('q') ?? '').isNotEmpty ? 'Nobody matches' : 'No accounts yet')
          else ...[
            for (final u in _list.items)
              LineTile(
                selected: a.p('id') == u.str('id'),
                leading: PersonAvatar(id: u.str('id'), name: u.str('name'), photo: u.n('photo'), size: 40),
                title: Text(u.str('name')),
                subtitle: Text('${u.str('phone')}${u.s('email') != null ? ' · ${u.str('email')}' : ''}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (wide)
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Text('joined ${date(u.n('created'))}', style: Ex.mutedSmall),
                      ),
                    StatusChip(label(userStatus, u.n('status'))),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right, size: 20, color: Ex.faint),
                  ],
                ),
                onTap: () => widget.open(u.str('id')),
              ),
            if (_list.next != null) ShowMore(busy: _list.more, onPressed: _list.loadMore),
          ],
        ],
      ),
    );
  }
}

// ---------- suspensions ----------

class _SuspensionList extends StatefulWidget {
  const _SuspensionList({required this.head, required this.open, required this.version});
  final List<Widget> head;
  final void Function(String id) open;
  final int version;
  @override
  State<_SuspensionList> createState() => _SuspensionListState();
}

class _SuspensionListState extends State<_SuspensionList> {
  String _status = '';

  @override
  Widget build(BuildContext context) {
    return _Reload(
      deps: '$_status|${widget.version}',
      load: () => api.suspensions(int.tryParse(_status)),
      builder: (context, list, loading, error, reload) => PageScroll(
        onRefresh: reload,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...widget.head,
            FilterBar(
              children: [
                SelectFilter(
                  label: 'Suspension status',
                  value: _status,
                  options: [
                    ('', 'Open (active, disputed or in review)'),
                    for (final s in [0, 1, 2, 3]) ('$s', suspensionStatus[s]!.$1),
                  ],
                  onChanged: (v) => setState(() => _status = v),
                ),
              ],
            ),
            if (error != null)
              ErrorState(error: error, retry: reload)
            else if (list == null)
              const Skeleton(rows: 4)
            else if (list.isEmpty)
              const EmptyState(icon: Icons.block, title: 'No suspensions here')
            else
              for (final s in list) _SuspensionRow(s: s, open: widget.open, onDone: reload),
          ],
        ),
      ),
    );
  }
}

/// Loads a list and keeps the old one on screen while it reloads.
class _Reload extends StatefulWidget {
  const _Reload({required this.deps, required this.load, required this.builder});
  final Object deps;
  final Future<List<Json>> Function() load;
  final Widget Function(BuildContext, List<Json>?, bool loading, Object? error, Future<void> Function() reload) builder;
  @override
  State<_Reload> createState() => _ReloadState();
}

class _ReloadState extends State<_Reload> {
  List<Json>? _list;
  Object? _error;
  bool _loading = true;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    _run();
  }

  @override
  void didUpdateWidget(covariant _Reload old) {
    super.didUpdateWidget(old);
    if (old.deps != widget.deps) _run();
  }

  Future<void> _run() async {
    final seq = ++_seq;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final l = await widget.load();
      if (mounted && seq == _seq) setState(() => _list = l);
    } catch (e) {
      if (mounted && seq == _seq) setState(() => _error = e);
    } finally {
      if (mounted && seq == _seq) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _list, _loading, _error, _run);
}

class _SuspensionRow extends StatelessWidget {
  const _SuspensionRow({required this.s, required this.open, required this.onDone});
  final Json s;
  final void Function(String id) open;
  final VoidCallback onDone;
  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LinkText(
          s.str('name'),
          style: Ex.text(size: 15, weight: FontWeight.w600),
          onTap: () => open(s.str('user')),
        ),
        const SizedBox(height: 2),
        Text('${s.str('phone')} · ${ago(s.n('created'))}${s.i('ends') > 0 ? ' · ends ${date(s.n('ends'))}' : ''}', style: Ex.mutedSmall),
        const SizedBox(height: 4),
        Text(s.str('reason'), style: Ex.text(size: 14)),
        if ((s.s('dispute') ?? '').isNotEmpty) _Quote(s.str('dispute')),
      ],
    );
    final side = [StatusChip(label(suspensionStatus, s.n('status'))), ...resolveButtons(context, s, onDone)];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Ex.line2)),
      ),
      child: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: text),
                const SizedBox(width: 12),
                Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: side),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                text,
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: side),
              ],
            ),
    );
  }
}

class _Quote extends StatelessWidget {
  const _Quote(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 6),
    padding: const EdgeInsets.only(left: 10),
    decoration: const BoxDecoration(
      border: Border(left: BorderSide(color: Ex.line3, width: 3)),
    ),
    child: Text(
      '“$text”',
      style: Ex.text(size: 13.5, color: Ex.ink2).copyWith(fontStyle: FontStyle.italic),
    ),
  );
}

/// "Move to review" and "Lift suspension" for an open suspension, as the caller may.
List<Widget> resolveButtons(BuildContext context, Json s, VoidCallback onDone) {
  final status = s.i('status');
  if (status >= 3) return const [];
  Future<void> review() => confirmAction(
    context,
    title: 'Move to review?',
    body: 'Marks this suspension as being reviewed. The account stays suspended.',
    action: 'Move to review',
    danger: false,
    run: () async {
      await api.resolveSuspension(s.str('id'), 2);
      toast('Suspension in review');
      onDone();
    },
  );
  Future<void> lift() => confirmAction(
    context,
    title: 'Lift this suspension?',
    body: 'The account is active again once no other suspension is open.',
    action: 'Lift suspension',
    danger: false,
    run: () async {
      await api.resolveSuspension(s.str('id'), 3);
      toast('Suspension lifted');
      onDone();
    },
  );
  final small = OutlinedButton.styleFrom(minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 14));
  return [
    if (session.can('suspensions', 'review') && status != 2)
      OutlinedButton.icon(style: small, onPressed: review, icon: const Icon(Icons.rate_review_outlined, size: 16), label: const Text('Move to review')),
    if (session.can('suspensions', 'lift'))
      OutlinedButton.icon(style: small, onPressed: lift, icon: const Icon(Icons.check, size: 16), label: const Text('Lift suspension')),
  ];
}

// ---------- detail ----------

class UserDetail extends StatefulWidget {
  const UserDetail({super.key, required this.id, required this.onChanged, required this.leave});
  final String id;
  final VoidCallback onChanged;
  final void Function(String path) leave;
  @override
  State<UserDetail> createState() => _UserDetailState();
}

class _UserDetailState extends State<UserDetail> {
  Json? _u;
  Object? _error;

  bool get _self => session.account?.s('id') == widget.id;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final u = await api.user(widget.id);
      if (mounted) setState(() => _u = u);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _changed() async {
    await _load();
    widget.onChanged();
  }

  Future<void> _edit(Json u) => openForm(
    context,
    title: 'Edit contact details',
    submit: 'Save',
    fields: [
      FieldSpec('name', 'Name', required: true, max: 100, value: u.str('name')),
      FieldSpec('email', 'Email', type: FieldType.email, max: 200, value: u.str('email')),
    ],
    onSubmit: (v) async {
      await api.updateUser(u.str('id'), name: v.text('name'), email: v.text('email'));
      toast('Details saved');
      await _changed();
    },
  );

  Future<void> _signOutAll(Json u) => confirmAction(
    context,
    title: 'Sign ${u.str('name')} out everywhere?',
    body: 'Every device they use is signed out. They can sign in again with a code.',
    action: 'Sign out everywhere',
    run: () async {
      await api.revokeUserSessions(u.str('id'));
      toast('Signed out everywhere');
      await _changed();
    },
  );

  Future<void> _signOutDevice(Json u, Json s) => confirmAction(
    context,
    title: 'Sign out ${s.str('name')}?',
    body: '${u.str('name')} is signed out on this device only. Their other devices stay signed in.',
    action: 'Sign out device',
    run: () async {
      try {
        await api.revokeUserSession(u.str('id'), s.str('id'));
        toast('${s.str('name')} signed out');
      } on ApiError catch (e) {
        // Already ended (signed out or expired meanwhile): the list was just out of date.
        if (e.code != 'session_not_found') rethrow;
        toast('That device was already signed out');
      }
      await _changed();
    },
  );

  Future<void> _suspend(Json u) => openForm(
    context,
    title: 'Suspend ${u.str('name')}',
    intro: 'They are signed out everywhere and cannot sign in until the suspension is lifted or ends.',
    submit: 'Suspend',
    danger: true,
    fields: const [
      FieldSpec('reason', 'Reason', type: FieldType.textarea, required: true, max: 1000, hint: 'Shown to them.'),
      FieldSpec('ends', 'Ends on', type: FieldType.date, hint: 'Leave empty to suspend until lifted.'),
    ],
    onSubmit: (v) async {
      final day = v.ms('ends');
      // The end of the chosen day.
      final ends = day == null ? null : DateTime.fromMillisecondsSinceEpoch(day).copyWith(hour: 23, minute: 59, second: 59).millisecondsSinceEpoch;
      await api.suspend(u.str('id'), reason: v.text('reason')!, ends: ends);
      toast('${u.str('name')} suspended');
      await _changed();
    },
  );

  @override
  Widget build(BuildContext context) {
    if (_error != null) return ErrorState(error: _error, retry: _load);
    final u = _u;
    if (u == null) return const Padding(padding: EdgeInsets.all(22), child: Skeleton(rows: 6, height: 44));
    final staff = u.obj('staff');
    final canRevoke = session.can('sessions', 'revoke any');

    return RefreshIndicator(
      onRefresh: _changed,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 32),
        children: [
          Row(
            children: [
              PersonAvatar(id: u.str('id'), name: u.str('name'), photo: u.n('photo'), size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(u.str('name'), style: Ex.heading(size: 20)),
                    const SizedBox(height: 2),
                    SelectableText('${u.str('phone')}${u.s('email') != null ? ' · ${u.str('email')}' : ''}', style: Ex.mutedSmall),
                    const SizedBox(height: 6),
                    StatusChip(label(userStatus, u.n('status'))),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_self)
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('This is you. Change your own details under ', style: Ex.mutedSmall),
                LinkText('Profile', style: Ex.text(size: 13), onTap: () => openProfile(context)),
                Text('.', style: Ex.mutedSmall),
              ],
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (session.can('users', 'support edit')) Tip(icon: Icons.edit_outlined, label: 'Edit contact details', onPressed: () => _edit(u)),
                if (canRevoke)
                  OutlinedButton.icon(onPressed: () => _signOutAll(u), icon: const Icon(Icons.logout, size: 18), label: const Text('Sign out everywhere')),
                if (session.can('suspensions', 'suspend') && u.i('status') != 3)
                  OutlinedButton.icon(
                    onPressed: () => _suspend(u),
                    style: OutlinedButton.styleFrom(foregroundColor: Ex.redInk),
                    icon: const Icon(Icons.block, size: 18),
                    label: const Text('Suspend'),
                  ),
              ],
            ),
          const SizedBox(height: 10),
          Fact.text('Joined', date(u.n('created'))),
          Fact.text('Last code', u.i('verified') > 0 ? ago(u.n('verified')) : 'Never signed in'),
          Fact.text('Terms', u.i('terms') > 0 ? 'Accepted ${date(u.n('terms'))}' : 'Not accepted'),
          Fact.text('Eduxal staff', staff == null ? 'No' : '${staff.str('title')} · ${staffStatus[staff.n('status')]?.$1 ?? ''}'),

          DetailBlock(
            title: 'Schools',
            children: [
              if (u.list('memberships').isEmpty) const Muted('Not in any school.'),
              for (final m in u.list('memberships'))
                ItemLine(
                  title: Row(
                    children: [
                      Flexible(
                        child: session.canAny('schools', 'view')
                            ? LinkText(m.str('name'), onTap: () => widget.leave('/schools/${m.str('id')}'))
                            : Text(m.str('name'), overflow: TextOverflow.ellipsis),
                      ),
                      if (m.b('owner')) ...[const SizedBox(width: 6), const ToneChip('Owner', tone: Tone.info)],
                    ],
                  ),
                  trailing: [StatusChip(label(memberStatus, m.n('status')))],
                ),
            ],
          ),

          DetailBlock(
            title: 'Signed-in devices',
            children: [
              if (u.list('sessions').isEmpty) const Muted('No active sessions.'),
              for (final s in u.list('sessions'))
                ItemLine(
                  leading: Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(color: Ex.paper3, shape: BoxShape.circle),
                    child: const Icon(Icons.devices_outlined, size: 16, color: Ex.muted),
                  ),
                  title: Text(s.str('name')),
                  sub: Text('${platformName[s.i('platform')] ?? 'Device'} · since ${dateTime(s.n('created'))}'),
                  trailing: [
                    if (!_self && canRevoke) Tip(icon: Icons.logout, size: 18, label: 'Sign out ${s.str('name')}', onPressed: () => _signOutDevice(u, s)),
                  ],
                ),
            ],
          ),

          DetailBlock(
            title: 'Suspensions',
            children: [
              if (u.list('suspensions').isEmpty) const Muted('Never suspended.'),
              for (final s in u.list('suspensions'))
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: Ex.line2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.str('reason'), style: Ex.text(size: 14.5)),
                      const SizedBox(height: 2),
                      Text('${date(s.n('created'))}${s.i('ends') > 0 ? ' → ${date(s.n('ends'))}' : ''}', style: Ex.mutedSmall),
                      if ((s.s('dispute') ?? '').isNotEmpty) _Quote(s.str('dispute')),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [StatusChip(label(suspensionStatus, s.n('status'))), ...resolveButtons(context, s, _changed)],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
