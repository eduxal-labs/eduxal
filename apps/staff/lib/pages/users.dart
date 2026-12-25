// Users: find anyone by name, phone or email; see their schools and devices; sign them
// out everywhere; suspend them and resolve suspensions (?tab=suspensions).

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import 'account.dart';
import '../labels.dart';
import '../names.dart';
import '../route_args.dart';
import '../session.dart';
import 'schools_kit.dart';
import '../phone_field.dart';
import 'staff_shared.dart' show showSheet;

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
    final id = await showSheet<String>(context, (c) => const _InviteDialog(), maxWidth: 520);
    if (!mounted || id == null) return;
    setState(() => _version++);
    if (id.isNotEmpty) _open(id);
  }

  @override
  Widget build(BuildContext context) {
    _panel.sync(session.canAny('users', 'view') ? a.p('id') : null);
    final head = [
      PageHead(
        title: 'Users',
        sub: 'Everyone with an Eduxal account. Staff see contact details only; learner records stay inside each school.',
        // The + belongs to People: suspensions are not added from here.
        actions: [
          if (session.can('users', 'invite') && !_suspensionsTab) Tip(icon: LucideIcons.userPlus, label: 'Invite someone', primary: true, onPressed: _invite),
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
            Group(
              children: [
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
                      ],
                    ),
                    onTap: () => widget.open(u.str('id')),
                  ),
              ],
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
  String _q = '';
  List<Json> _shown(List<Json> l) =>
      _q.isEmpty ? l : l.where((s) => s.str('name').toLowerCase().contains(_q) || s.str('phone').replaceAll(' ', '').contains(_q.replaceAll(' ', ''))).toList();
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
                SearchField(initial: _q, hint: 'Name or phone', onSearch: (v) => setState(() => _q = v.trim().toLowerCase())),
                SelectFilter(
                  label: 'Status',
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
            else if (_shown(list).isEmpty)
              EmptyState(icon: Icons.block, title: _q.isEmpty ? 'No suspensions here' : 'No suspensions match')
            else
              Group(
                children: [for (final s in _shown(list)) _SuspensionRow(s: s, open: widget.open, onDone: reload)],
              ),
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
        Text(s.str('name'), style: Ex.text(size: 15, weight: FontWeight.w500)),
        const SizedBox(height: 2),
        Text('${s.str('phone')} · ${ago(s.n('created'))}${s.i('ends') > 0 ? ' · ends ${date(s.n('ends'))}' : ''}', style: Ex.mutedSmall),
        const SizedBox(height: 4),
        Text(s.str('reason'), style: Ex.text(size: 14)),
        if ((s.s('dispute') ?? '').isNotEmpty) _Quote(s.str('dispute')),
      ],
    );
    final side = [StatusChip(label(suspensionStatus, s.n('status'))), ...resolveButtons(context, s, onDone)];
    return InkWell(
      onTap: () => open(s.str('user')),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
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
  return [
    if (session.can('suspensions', 'review') && status != 2) Tip(icon: LucideIcons.squareCheckBig, size: 16, label: 'Move to review', onPressed: review),
    if (session.can('suspensions', 'lift')) Tip(icon: Icons.check, size: 16, label: 'Lift suspension', onPressed: lift),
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

  /// What the person is, in plain words, for the subtitle.
  String _who(Json u) {
    final staff = u.obj('staff');
    if (staff != null && staff.str('title').isNotEmpty) return '${staff.str('title')} at Eduxal';
    final m = u.list('memberships');
    if (m.any((x) => x.b('owner'))) return 'School owner';
    if (m.isNotEmpty) return m.length == 1 ? 'Member of ${m.first.str('name')}' : 'Member of ${m.length} schools';
    return 'Eduxal account';
  }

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
        padding: EdgeInsets.fromLTRB(isWide(context) ? 22 : 16, 18, isWide(context) ? 22 : 16, 32),
        children: [
          DetailHero(
            leading: PersonAvatar(id: u.str('id'), name: u.str('name'), photo: u.n('photo'), size: isWide(context) ? 56 : 72),
            title: u.str('name'),
            subtitle: '${_who(u)} · ${u.str('phone')}',
            chips: [StatusChip(label(userStatus, u.n('status')))],
          ),
          NeedsAttention([
            for (final x in u.list('suspensions'))
              if ((x.s('dispute') ?? '').isNotEmpty && x.i('status') == 0) (text: 'Disputes a suspension', tone: Tone.bad),
            if (u.i('verified') == 0) (text: 'Has never signed in', tone: Tone.wait),
          ]),
          if (_self)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Wrap(
                alignment: isWide(context) ? WrapAlignment.start : WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('This is you. Change your own details under ', style: Ex.mutedSmall),
                  LinkText('Profile', style: Ex.text(size: 13), onTap: () => openProfile(context)),
                  Text('.', style: Ex.mutedSmall),
                ],
              ),
            )
          else
            DetailActions([
              if (session.can('users', 'support edit')) Tip(icon: Icons.edit_outlined, label: 'Edit', onPressed: () => _edit(u)),
              if (canRevoke) Tip(icon: Icons.logout, label: 'Sign out all', onPressed: () => _signOutAll(u)),
              if (session.can('suspensions', 'suspend') && u.i('status') != 3)
                Tip(icon: Icons.block, label: 'Suspend', danger: true, onPressed: () => _suspend(u)),
            ]),
          KeyFacts([
            KeyFact('Schools', n(u.list('memberships').length)),
            KeyFact('Devices', n(u.list('sessions').length)),
            KeyFact('Last signed in', u.i('verified') > 0 ? ago(u.n('verified')) : 'Never', tone: u.i('verified') > 0 ? null : Tone.wait),
          ]),

          DetailBlock(
            title: 'Schools',
            count: u.list('memberships').length,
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
            count: u.list('sessions').length,
            children: [
              if (u.list('sessions').isEmpty) const Muted('No active sessions.'),
              for (final s in u.list('sessions'))
                ItemLine(
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: Ex.paper3, borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.smartphone_outlined, size: 16, color: Ex.muted),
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
                ItemLine(
                  top: true,
                  title: Text(s.str('reason')),
                  sub: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${date(s.n('created'))}${s.i('ends') > 0 ? ' → ${date(s.n('ends'))}' : ''}'),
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
          InfoRows([
            if (u.s('email') != null) ('Email', u.str('email')),
            ('Joined', date(u.n('created'))),
            ('Terms', u.i('terms') > 0 ? 'Accepted ${date(u.n('terms'))}' : 'Not accepted'),
            ('Eduxal staff', staff == null ? 'No' : '${staff.str('title')} · ${staffStatus[staff.n('status')]?.$1 ?? ''}'),
          ]),
        ],
      ),
    );
  }
}

/// Invite someone by phone, as the web's InviteDialog: name, a country picker with the local number, and an
/// optional email. Invite stays off until the name and number look right. Pops the new account's id.
class _InviteDialog extends StatefulWidget {
  const _InviteDialog();
  @override
  State<_InviteDialog> createState() => _InviteDialogState();
}

class _InviteDialogState extends State<_InviteDialog> {
  String _country = 'KE';
  final _name = TextEditingController();
  final _local = TextEditingController();
  final _email = TextEditingController();
  String? _error;
  bool _busy = false;

  List<Json> get _countries => phoneCountries(session.countries.value);
  String get _phone => fullPhone(_countries, _country, _local.text);
  bool get _valid => phoneLooksRight(_phone) && _name.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    for (final c in [_name, _local, _email]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _local, _email]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (_name.text.trim().isEmpty) return setState(() => _error = 'Enter their name.');
    if (!_valid) return setState(() => _error = 'Enter the phone number without the country code, e.g. 712 345 678.');
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final email = _email.text.trim();
      final r = await api.inviteUser(phone: _phone, name: _name.text.trim(), email: email.isEmpty ? null : email);
      final name = r.str('name');
      final first = name.split(RegExp(r'\s+')).first;
      toast(
        'Invited ${first.isEmpty ? name : first}. They can sign in with ${r.str('phone')}.${r.b('notified') ? '' : ' WhatsApp invite not sent yet; tell them yourself.'}',
      );
      if (mounted) Navigator.of(context).pop(r.s('id') ?? '');
    } catch (e) {
      setState(() {
        _busy = false;
        _error = e is ApiError && e.code == 'already_user'
            ? 'Someone already has an Eduxal account with this number. Search for them under Users.'
            : e is ApiError && e.code == 'email_taken'
            ? 'Another account already uses this email.'
            : errorText(e);
      });
    }
  }

  Widget _label(String t, {bool optional = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(text: t),
          if (optional)
            TextSpan(
              text: ' (optional)',
              style: Ex.text(size: 13, color: Ex.muted, weight: FontWeight.w400),
            ),
        ],
      ),
      style: Ex.text(size: 14, weight: FontWeight.w600),
    ),
  );

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(child: Text('Invite someone', style: Ex.heading(size: 19))),
            Tip(icon: Icons.close, label: 'Close', size: 18, onPressed: () => Navigator.of(context).pop()),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'They get an Eduxal account that becomes active when they first sign in with this number.',
          style: Ex.text(size: 14, color: Ex.muted, height: 1.45),
        ),
        const SizedBox(height: 14),
        _label('Name'),
        TextField(
          controller: _name,
          autofocus: true,
          maxLength: 100,
          decoration: const InputDecoration(counterText: ''),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 14),
        _label('Phone number'),
        ValueListenableBuilder(
          valueListenable: session.countries,
          builder: (context, _, _) => PhoneField(
            countries: _countries,
            country: _country,
            onCountry: (c) => setState(() => _country = c),
            controller: _local,
            onSubmitted: (_) => _submit(),
          ),
        ),
        const SizedBox(height: 14),
        _label('Email', optional: true),
        TextField(
          controller: _email,
          maxLength: 200,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(counterText: ''),
          onSubmitted: (_) => _submit(),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.error_outline, size: 16, color: Ex.redInk),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(_error!, style: Ex.text(size: 14, color: Ex.redInk)),
                ),
              ],
            ),
          ),
        const SizedBox(height: 18),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: const Text('Cancel')),
            FilledButton(onPressed: _busy || !_valid ? null : _submit, child: Text(_busy ? 'Inviting…' : 'Invite')),
          ],
        ),
      ],
    ),
  );
}
