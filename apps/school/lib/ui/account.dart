// Account: profile, sync state and what waits to sync, what you can do at this school (resources
// with action icons, the same display as role editing), devices, notification and language
// settings, and the account actions (change phone, leave a school, copy of your data, delete,
// sign out). A full page everywhere: big photo you can change, name, then grouped cards; sessions,
// permissions and edits open as sheets.

import 'package:country_flags/country_flags.dart';
import 'package:eduxal_core/eduxal_core.dart' hide Icons, CodeBoxes, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:url_launcher/url_launcher.dart';
import 'package:eduxal_school/ui/icons.dart';

import '../api.dart';
import '../data/access.dart';
import '../data/catalogue.dart';
import '../data/ids.dart';
import '../session.dart';
import '../sync/school.dart';
import '../screens/file_queue.dart' show FileUp, flushFiles, pendingMine, queueChanged, waitingEverywhere, waitingFiles;
import '../screens/office_a_common.dart' show resourceLabel, tableIcon;
import 'app_lock.dart';
import 'kit.dart';
import 'notifications.dart' show notifyKinds, notifyOn, openNotificationKinds;
import 'photo.dart';
import 'sign_in.dart' show CodeBoxes, CodeBoxesState, CountrySheet, fallbackCountries;
import 'summary.dart' show streamName;
import 'scope.dart';

Future<void> openAccount(BuildContext context, {SchoolCtx? school}) {
  Widget body(BuildContext c) => school == null
      ? const AccountBody()
      : School(
          ctx: school,
          child: AccountBody(school: school),
        );
  // a full page on every screen size (Geek: no sheet), centred and readable on wide screens
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute(
      builder: (c) => Scaffold(
        appBar: AppBar(
          shape: const Border(),
          leadingWidth: 72,
          leading: const Padding(
            padding: EdgeInsets.only(left: 16),
            child: Center(child: BackSquare()),
          ),
        ),
        body: Center(
          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 600), child: body(c)),
        ),
      ),
    ),
  );
}

class AccountBody extends StatefulWidget {
  const AccountBody({super.key, this.school, this.only});
  final SchoolCtx? school;

  /// Only these parts: 'photo', 'profile', 'sync', 'prefs', 'lock', 'school', 'sessions', 'more'. All of them when null (the page). The desktop
  /// menu (account_menu.dart) opens each part as a sheet of its own.
  final Set<String>? only;
  @override
  State<AccountBody> createState() => _AccountBodyState();
}

class _AccountBodyState extends State<AccountBody> {
  List<Json>? _sessions;
  bool _photoBusy = false;
  bool _show(String part) => widget.only == null || widget.only!.contains(part);

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  void _loadSessions() {
    api.sessions().then((s) {
      if (mounted) setState(() => _sessions = s);
    }, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    final schools = session.user.schools().where((s) => s['membership'] == 1).toList();
    final sch = widget.school;
    return ListenableBuilder(
      listenable: Listenable.merge([session, ...session.openSchools]),
      builder: (context, _) {
        final a = session.account;
        final inSheet = widget.only != null;
        return ListView(
          shrinkWrap: inSheet,
          physics: inSheet ? const NeverScrollableScrollPhysics() : null,
          padding: inSheet ? EdgeInsets.zero : const EdgeInsets.fromLTRB(20, 0, 20, 40),
          children: [
            if (_show('photo')) ...[
              Center(
                child: _PhotoHeader(busy: _photoBusy, onTap: _photoMenu),
              ),
              const SizedBox(height: 14),
              Text(
                a.str('name'),
                textAlign: TextAlign.center,
                style: Ex.heading(size: 22, weight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                a.str('phone'),
                textAlign: TextAlign.center,
                style: Ex.text(size: 15, color: kMuted),
              ),
            ],
            if (_show('profile'))
            Group(
              title: widget.only == null ? 'Profile' : '',
              top: widget.only == null ? 24 : 0,
              children: [
                ValueRow(icon: LucideIcons.user, label: 'Name', value: a.str('name'), onTap: _editName),
                ValueRow(icon: LucideIcons.phone, label: 'Phone', value: a.str('phone'), onTap: _changePhone),
                ValueRow(icon: LucideIcons.mail, label: 'Email', value: a.str('email'), empty: 'Add an email', onTap: _editEmail),
              ],
            ),
            if (_show('sync'))
            Group(
              title: 'Sync',
              children: [for (final s in schools) _SyncRow(sync: session.school(s['id'] as String), name: s['name'] as String)],
            ),
            if (_show('prefs') || _show('lock'))
            Group(
              title: widget.only == null ? 'Preferences' : '',
              top: widget.only == null ? 22 : 0,
              children: [
                if (_show('prefs'))
                Item(
                  icon: LucideIcons.bell,
                  title: 'Notifications',
                  meta: (() {
                    final off = notifyKinds.where((k) => !notifyOn(k.$1)).length;
                    return off == 0 ? 'All kinds on' : '$off of ${notifyKinds.length} kinds off';
                  })(),
                  chevron: true,
                  onTap: () async {
                    await openNotificationKinds(context);
                    if (mounted) setState(() {});
                  },
                ),
                if (_show('lock'))
                Item(
                  icon: LucideIcons.lock,
                  title: 'App lock',
                  meta: AppLock.on ? (AppLock.usesPin ? 'On · app PIN' : 'On · this device\'s lock') : 'Off',
                  trailing: Switch(value: AppLock.on, onChanged: (v) => _toggleLock(v)),
                  onTap: () => _toggleLock(!AppLock.on),
                ),
                if (_show('prefs'))
                Item(icon: LucideIcons.languages, title: 'Language', right: 'English', chevron: true, onTap: () => toast('More languages are coming.')),
              ],
            ),
            if (sch != null && _show('school'))
              Group(
                title: sch.name,
                children: [
                  Item(
                    icon: LucideIcons.shieldCheck,
                    title: 'Permissions',
                    meta: 'What you can do at ${sch.name}',
                    chevron: true,
                    onTap: () => openPermissions(context, sch),
                  ),
                  Item(icon: LucideIcons.doorOpen, title: 'Leave ${sch.name}', tint: Tint.red, danger: true, onTap: () => _leave(sch)),
                ],
              ),
            if (_show('sessions') && widget.only != null) _SessionsList(sessions: _sessions, onRevoke: _revoke),
            if (_show('more'))
            Group(
              title: '',
              children: [
                Item(icon: LucideIcons.laptop, title: 'Sessions', right: _sessions == null ? null : '${_sessions!.length}', chevron: true, onTap: _openSessions),
                Item(
                  icon: LucideIcons.fileText,
                  title: 'Terms and privacy',
                  meta: a['terms'] == null ? null : 'Accepted ${date(a['terms'] as int?)}',
                  chevron: true,
                  onTap: () => launchUrl(Uri.parse('https://eduxal.com/terms')),
                ),
                Item(icon: LucideIcons.download, title: 'Get a copy of your data', onTap: _export),
                Item(icon: LucideIcons.logOut, title: 'Sign out', onTap: _signOut),
                Item(icon: LucideIcons.trash2, title: 'Delete account', tint: Tint.red, danger: true, onTap: _delete),
              ],
            ),
            if (_show('more')) const AppVersion(),
          ],
        );
      },
    );
  }

  Future<void> _photoMenu() async {
    final waiting = pendingMine();
    final has = waiting != null ? !waiting.remove : session.account['photo'] != null;
    if (!has) return _pickPhoto();
    final pick = await openSheet<String>(
      context,
      title: 'Your photo',
      builder: (c) => CardList([
        Item(icon: LucideIcons.imagePlus, title: 'Choose a new photo', onTap: () => Navigator.pop(c, 'pick')),
        Item(icon: LucideIcons.trash2, title: 'Remove photo', tint: Tint.red, danger: true, onTap: () => Navigator.pop(c, 'remove')),
      ]),
    );
    if (!mounted) return;
    if (pick == 'pick') await _pickPhoto();
    if (pick == 'remove') {
      setState(() => _photoBusy = true);
      await removeMyPhoto(context);
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  Future<void> _pickPhoto() async {
    setState(() => _photoBusy = true);
    try {
      await changeMyPhoto(context);
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  Future<void> _editName() async {
    final ok = await openForm(
      context,
      title: 'Your name',
      fields: [FieldSpec('name', 'Full name', value: session.account.str('name'), required: true, max: 80)],
      submit: 'Save',
      onSubmit: (v) async => session.setAccount(await api.updateAccount(name: v.str('name').trim())),
    );
    if (ok) done('Name saved.');
  }

  Future<void> _editEmail() async {
    final ok = await openForm(
      context,
      title: 'Your email',
      intro: 'Optional. Used for receipts and a copy of your data.',
      fields: [FieldSpec('email', 'Email', type: FieldType.email, value: session.account.str('email'))],
      submit: 'Save',
      onSubmit: (v) async {
        final e = v.str('email').trim();
        session.setAccount(await api.updateAccount(email: e.isEmpty ? null : e));
      },
    );
    if (ok) done('Email saved.');
  }

  Future<void> _openSessions() async {
    await openSheet<void>(
      context,
      title: 'Sessions',
      builder: (c) => StatefulBuilder(builder: (c, set) => _SessionsList(sessions: _sessions, onRevoke: (d) async {
        await _revoke(d);
        set(() {});
      })),
    );
    _loadSessions();
  }

  Future<void> _revoke(Json d) async {
    final ok = await confirm(
      context,
      title: 'Sign out ${deviceName(d)}?',
      body: 'That device will need a new code to sign in again. Work it has not sent yet stays on it.',
      yes: 'Logout',
      danger: true,
    );
    if (!ok) return;
    try {
      await api.revokeSession(d.str('id'));
      setState(() => _sessions?.remove(d));
      done('Device signed out.');
    } catch (e) {
      toastError(e);
    }
  }

  Future<void> _leave(SchoolCtx s) => leaveSchool(context, s);
  Future<void> _export() => exportMyData();
  Future<void> _delete() => deleteMyAccount(context);
  Future<void> _signOut() => signOutAccount(context);
  Future<void> _toggleLock(bool on) async {
    await setAppLock(context, on);
    if (mounted) setState(() {});
  }

  Future<void> _changePhone() async {
    final phone = await openSheet<String>(context, title: 'Change phone number', builder: (c) => const ChangePhone());
    if (phone != null) done('Your number is now $phone.');
  }





}

/// The devices signed in: this one first, then the newest. Each can be signed out.
class _SessionsList extends StatelessWidget {
  const _SessionsList({required this.sessions, required this.onRevoke});
  final List<Json>? sessions;
  final Future<void> Function(Json d) onRevoke;
  @override
  Widget build(BuildContext context) {
    final list = sessions;
    if (list == null) return const Padding(padding: EdgeInsets.all(16), child: LinearProgressIndicator());
    final sorted = [...list]..sort((x, y) => (y['current'] == true ? 1 : 0) - (x['current'] == true ? 1 : 0));
    return CardList([for (final d in sorted) SessionRow(key: ValueKey(d.str('id')), session: d, onSignOut: () => onRevoke(d))]);
  }
}

class _SyncRow extends StatelessWidget {
  const _SyncRow({required this.sync, required this.name});
  final SchoolSync sync;
  final String name;
  @override
  Widget build(BuildContext context) {
    final w = sync.waiting;
    final off = sync.link == Link.offline;
    return Item(
      icon: off ? LucideIcons.cloudOff : LucideIcons.cloudCheck,
      tint: off ? Tint.amber : Tint.teal,
      title: name,
      meta: off ? (w > 0 ? '$w changes saved on this device, waiting to send' : 'Offline, nothing waiting') : (w > 0 ? 'Sending $w changes…' : 'Up to date'),
      trailing: IconButton(
        tooltip: 'Sync now',
        icon: const Icon(LucideIcons.refreshCw, size: 20),
        onPressed: () {
          sync.syncNow();
          if (sync.link == Link.offline) toast('You are offline. Everything is saved and sends when you are back online.');
        },
      ),
    );
  }
}

/// Opens what this person may do at [school], as a sheet.
Future<void> openPermissions(BuildContext context, SchoolCtx school) => openSheet<void>(context, title: 'Permissions at ${school.name}', builder: (_) => PermissionsView(ctx: school));

/// The area a table belongs to, in the words people use for it.
String areaOfTable(String table) {
  for (final a in areas) {
    if (a.tables.contains(table)) return a.title;
  }
  const facilities = {'stores', 'stock', 'batches', 'movements', 'counts', 'assets', 'services', 'books', 'copies', 'loans', 'houses', 'housestaff', 'cubes', 'beds', 'rolls', 'leaves', 'menus', 'meals', 'labs', 'bookings'};
  if (facilities.contains(table)) return 'Facilities and stock';
  const money = {'categories', 'expenses', 'purchases', 'needs', 'deliveries', 'pay', 'adjusts', 'runs', 'payslips', 'closings', 'tallies', 'advances', 'recoveries', 'charges', 'payrules'};
  if (money.contains(table)) return 'Finance';
  const learning = {'curriculums', 'grades', 'subjects', 'topics', 'lessons', 'assessments', 'homeworks', 'registers', 'attendance', 'progress', 'results', 'answers'};
  if (learning.contains(table)) return 'Teaching';
  return 'The school';
}

/// What you may do at this school, in plain words: your roles (where each applies and until when), then the things you may do, grouped by
/// area, each with where it applies (the whole school, a class, a department, your own children) and the role that gives it. An owner may do
/// everything. Lines whose condition does not hold for you are left out.
class PermissionsView extends StatelessWidget {
  const PermissionsView({super.key, required this.ctx});
  final SchoolCtx ctx;

  @override
  Widget build(BuildContext context) {
    final a = ctx.access;
    final cat = Catalogue.current!;
    if (a.owner) {
      return Group(
        title: '',
        top: 0,
        children: [Item(icon: Icons.verified_user_outlined, tint: Tint.teal, title: 'Everything at ${ctx.name}', meta: 'You are an owner, so you may do everything here.')],
      );
    }
    final db = ctx.db;
    final names = <String, String>{for (final r in db.select('SELECT id, name FROM roles')) hexOf(r['id']): r['name'] as String};
    final now = DateTime.now().millisecondsSinceEpoch;
    final mine = [for (final h in a.held) if (h.expires == null || h.expires! > now) h];
    final roleRows = <Widget>[
      for (final h in mine)
        if (names[h.role] != null)
          Item(
            icon: LucideIcons.badgeCheck,
            title: names[h.role]!,
            meta: [_where(ctx, h.scope, h.object, everyone: h.everyone), if (h.expires != null) 'until ${date(h.expires)}' else 'no end date'].join(' · '),
          ),
    ];
    // resource -> action -> places
    final byRes = <int, Map<int, Set<String>>>{};
    for (final g in a.grants) {
      if (!a.applies(g)) continue;
      byRes.putIfAbsent(g.resource, () => {}).putIfAbsent(g.action, () => {}).add(_place(ctx, g, cat));
    }
    // which of your roles give an action (known when this device holds the roles' lines)
    final lines = <String, Set<String>>{};
    for (final r in db.select('SELECT role, resource, action FROM permissions')) {
      final role = hexOf(r['role']);
      if (mine.any((h) => h.role == role) && names[role] != null) lines.putIfAbsent('${r['resource']}.${r['action']}', () => {}).add(names[role]!);
    }
    final byArea = <String, List<Widget>>{};
    for (final e in byRes.entries) {
      final r = cat.id(e.key);
      if (r == null) continue;
      final acts = [for (final act in e.value.entries) (r.actionId(act.key)?.label ?? 'Do something', act.value, lines['${e.key}.${act.key}'] ?? const <String>{})];
      final places = {for (final x in acts) ...x.$2};
      final from = {for (final x in acts) ...x.$3};
      byArea.putIfAbsent(areaOfTable(r.table), () => []).add(
        Item(
          icon: tableIcon(r.table),
          title: resourceLabel(r.table),
          meta: [
            acts.map((x) => x.$1.toLowerCase()).join(', '),
            _you(places.length == 1 ? places.first : places.join('; ')),
            if (from.isNotEmpty) 'from ${from.join(', ')}',
          ].where((t) => t.isNotEmpty).join(' · '),
        ),
      );
    }
    final children = <Widget>[
      if (roleRows.isNotEmpty) Group(title: 'Your roles', top: 0, children: roleRows),
      for (final e in (byArea.entries.toList()..sort((x, y) => x.key.compareTo(y.key)))) Group(title: e.key, top: roleRows.isEmpty && e.key == byArea.keys.first ? 0 : 18, children: e.value),
      if (byArea.isEmpty) const Group(title: '', top: 0, empty: 'Nothing beyond reading notices and the timetable.', children: []),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
  }

  /// The catalogue's words are about a holder ("they teach"); here they are about you.
  static String _you(String t) => t.replaceAll(RegExp(r'\bthey are\b'), 'you are').replaceAll(RegExp(r'\bthey\b'), 'you').replaceAll(RegExp(r'\btheir\b'), 'your');

  static String _where(SchoolCtx s, int scope, String object, {bool everyone = false}) {
    final o = bytesOf(object);
    final where = switch (scope) {
      Scope.school => everyone ? 'everyone at the school' : 'whole school',
      Scope.stream => streamName(s.db, object),
      Scope.grade => (s.db.value('SELECT name FROM grades WHERE id = ?', [o]) as String?) ?? 'a grade',
      Scope.student => (s.db.value('SELECT name FROM students WHERE id = ?', [o]) as String?) ?? 'a student',
      Scope.department => (s.db.value('SELECT name FROM departments WHERE id = ?', [o]) as String?) ?? 'a department',
      _ => 'some places',
    };
    return where;
  }

  String _place(SchoolCtx s, Grant g, Catalogue cat) {
    final limits = cat.limitWords(g.rule, g.guard, path: g.path);
    final where = switch (g.scope) {
      Scope.school => 'whole school',
      Scope.stream => g.object == null ? 'a class' : streamName(s.db, g.object!),
      Scope.grade => (s.db.value('SELECT name FROM grades WHERE id = ?', [bytesOf(g.object ?? '')]) as String?) ?? 'a grade',
      Scope.student => (s.db.value('SELECT name FROM students WHERE id = ?', [bytesOf(g.object ?? '')]) as String?) ?? 'a student',
      Scope.department => (s.db.value('SELECT name FROM departments WHERE id = ?', [bytesOf(g.object ?? '')]) as String?) ?? 'a department',
      _ => 'some places',
    };
    if (limits == null) return where;
    return g.scope == Scope.school ? limits : '$where, $limits';
  }
}

/// The photo at the top of the account page: big and round, with a camera button to change it.
class _PhotoHeader extends StatelessWidget {
  const _PhotoHeader({required this.busy, required this.onTap});
  final bool busy;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Change your photo',
    child: GestureDetector(
      onTap: busy ? null : onTap,
      child: SizedBox(
        width: 112,
        height: 112,
        child: Stack(
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Ex.white,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Ex.ink.withValues(alpha: 0.08), blurRadius: 18, offset: const Offset(0, 6))],
              ),
              child: const MyPhoto(size: 104),
            ),
            if (busy)
              const Positioned.fill(
                child: Center(child: SizedBox(width: 32, height: 32, child: CircularProgressIndicator(strokeWidth: 3))),
              ),
            Positioned(
              left: 0,
              top: 0,
              child: ValueListenableBuilder<int>(
                valueListenable: queueChanged,
                builder: (context, _, _) {
                  final q = pendingMine();
                  if (q == null) return const SizedBox.shrink();
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: q.up == FileUp.failed ? Ex.redSoft : Ex.amberSoft, borderRadius: BorderRadius.circular(99)),
                    child: Text(q.up == FileUp.failed ? 'Not sent' : 'Waiting', style: Ex.text(size: 11.5, weight: FontWeight.w700, color: q.up == FileUp.failed ? Ex.redInk : Ex.amberInk)),
                  );
                },
              ),
            ),
            Positioned(
              right: 0,
              bottom: 2,
              child: Tooltip(
                message: 'Change your photo',
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Ex.tealInk,
                    shape: BoxShape.circle,
                    border: Border.all(color: Ex.white, width: 3),
                  ),
                  child: const Icon(LucideIcons.camera, size: 15, color: Ex.white),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Change your number: pick the country, type the number, then the 6-digit code sent to the new
/// number on WhatsApp. Pops the new number when it is changed.
class ChangePhone extends StatefulWidget {
  const ChangePhone({super.key});
  @override
  State<ChangePhone> createState() => _ChangePhoneState();
}

class _ChangePhoneState extends State<ChangePhone> {
  List<Json> _countries = [];
  String _country = 'KE';
  final _local = TextEditingController();
  final _code = GlobalKey<CodeBoxesState>();
  String? _sent;
  String _devCode = '';
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final mine = session.account.str('phone');
    api.countries().then((c) {
      if (!mounted || c.isEmpty) return;
      setState(() {
        _countries = c;
        // start on the country of the current number
        final m = c.where((x) => x.str('prefix').isNotEmpty && mine.startsWith(x.str('prefix'))).firstOrNull;
        if (m != null) _country = m.str('code');
      });
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _local.dispose();
    super.dispose();
  }

  List<Json> get _list => _countries.isEmpty ? fallbackCountries.map((m) => Json.from(m)).toList() : _countries;
  String get _prefix => _list.where((c) => c['code'] == _country).map((c) => c.str('prefix')).firstOrNull ?? '+254';
  String get _full => '$_prefix${_local.text.replaceAll(RegExp(r'\D'), '').replaceFirst(RegExp(r'^0+'), '')}';

  Future<void> _go(Future<void> Function() f) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await f();
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send() async {
    final p = _full;
    if (!RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(p)) return setState(() => _error = 'Enter the new number, for example 712 345 678.');
    if (p == session.account.str('phone')) return setState(() => _error = 'That is already your number.');
    await _go(() async {
      final r = await api.changePhone(p);
      setState(() {
        _sent = p;
        _devCode = r.str('code');
      });
    });
  }

  Future<void> _verify(String code) async {
    if (code.length != 6) return;
    await _go(() async {
      session.setAccount(await api.verifyPhone(_sent!, code));
      if (mounted) Navigator.of(context).pop(_sent);
    });
    if (_error != null) _code.currentState?.clear();
  }

  @override
  Widget build(BuildContext context) {
    final err = _error == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(_error!, style: Ex.text(size: 14, color: Ex.redInk)),
          );
    if (_sent == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('A 6-digit code goes to the new number on WhatsApp.', style: Ex.text(size: 14.5, color: kMuted)),
          const SizedBox(height: 14),
          Row(
            children: [
              OutlinedButton(
                onPressed: () async {
                  final picked = await showModalBottomSheet<String>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    constraints: const BoxConstraints(maxWidth: 520),
                    builder: (c) => CountrySheet(countries: _list, value: _country),
                  );
                  if (picked != null) setState(() => _country = picked);
                },
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 54),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CountryFlag.fromCountryCode(_country, theme: const ImageTheme(width: 24, height: 17, shape: RoundedRectangle(3))),
                    const SizedBox(width: 8),
                    Text(_prefix, style: Ex.text(size: 17, weight: FontWeight.w600)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _local,
                  autofocus: true,
                  keyboardType: TextInputType.phone,
                  style: Ex.text(size: 17, weight: FontWeight.w600),
                  decoration: const InputDecoration(hintText: '712 345 678'),
                  onSubmitted: (_) => _send(),
                ),
              ),
            ],
          ),
          err,
          const SizedBox(height: 18),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _busy ? null : _send,
            child: Text(_busy ? 'Sending…' : 'Send'),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text.rich(
          TextSpan(
            style: Ex.text(size: 14.5, color: kMuted),
            children: [
              const TextSpan(text: 'Enter the 6 digits sent on WhatsApp to '),
              TextSpan(
                text: _sent,
                style: Ex.text(size: 14.5, weight: FontWeight.w700),
              ),
              const TextSpan(text: '.'),
            ],
          ),
        ),
        if (_devCode.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Ex.amberSoft, borderRadius: BorderRadius.circular(10)),
            child: Text('Development server: the code is $_devCode', style: Ex.text(size: 14, color: Ex.amberInk)),
          ),
        const SizedBox(height: 14),
        CodeBoxes(key: _code, enabled: !_busy, onComplete: _verify),
        err,
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(onPressed: _busy ? null : () => setState(() => _sent = null), child: const Text('Change')),
        ),
      ],
    );
  }
}

/// "Eduxal on Linux" -> "Linux": the app's name adds nothing in a list of your own devices.
String deviceName(Json d) {
  final n = d.str('name').replaceFirst(RegExp(r'^Eduxal (on )?', caseSensitive: false), '').trim();
  return n.isEmpty ? 'A device' : n;
}

IconData _deviceIcon(Json d) {
  final n = d.str('name').toLowerCase();
  if (d['platform'] == 0 || d['platform'] == 1 || RegExp('android|iphone|ipad|phone').hasMatch(n)) return LucideIcons.smartphone;
  if (n.contains('web')) return LucideIcons.globe;
  return LucideIcons.laptop;
}

String _platform(Json d) {
  final n = d.str('name').toLowerCase();
  return switch (d['platform']) {
    0 => 'Android',
    1 => 'iPhone or iPad',
    3 => 'Windows',
    _ =>
      n.contains('mac')
          ? 'Mac'
          : n.contains('linux')
          ? 'Linux'
          : n.contains('web')
          ? 'Web browser'
          : 'Computer',
  };
}

/// One signed-in device: icon, name and one short fact on a single line (aligned in columns for a
/// quick scan); tap to see the details and sign it out.
class SessionRow extends StatefulWidget {
  const SessionRow({super.key, required this.session, required this.onSignOut});
  final Json session;
  final VoidCallback onSignOut;
  @override
  State<SessionRow> createState() => _SessionRowState();
}

class _SessionRowState extends State<SessionRow> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.session;
    final current = d['current'] == true;
    Widget fact(String k, String v) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84,
            child: Text(k, style: Ex.text(size: 13.5, color: kMuted)),
          ),
          Expanded(
            child: Text(v, style: Ex.text(size: 13.5, color: Ex.ink)),
          ),
        ],
      ),
    );
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => setState(() => _open = !_open),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  SizedBox(width: 28, child: Icon(_deviceIcon(d), size: 20, color: current ? Ex.tealInk : kBody)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      deviceName(d),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Ex.text(size: 15, color: Ex.ink),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 96,
                    child: current
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(color: Ex.teal, shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 6),
                              Text('This device', style: Ex.text(size: 13, color: Ex.tealInk)),
                            ],
                          )
                        : Text(
                            _short(d['created'] as int?),
                            textAlign: TextAlign.right,
                            style: Ex.text(size: 13, color: kMuted),
                          ),
                  ),
                  const SizedBox(width: 6),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: const Icon(LucideIcons.chevronDown, size: 18, color: Ex.faint),
                  ),
                ],
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 180),
                alignment: Alignment.topCenter,
                child: !_open
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsets.only(left: 40, top: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            fact('Type', _platform(d)),
                            fact('Signed in', dateTime(d['created'] as int?)),
                            if (d['expires'] != null) fact('Expires', date(d['expires'] as int?)),
                            if (!current)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                  style: TextButton.styleFrom(foregroundColor: Ex.redInk, padding: const EdgeInsets.symmetric(horizontal: 0)),
                                  onPressed: widget.onSignOut,
                                  icon: const Icon(LucideIcons.logOut, size: 17),
                                  label: const Text('Logout'),
                                ),
                              ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// "Today", "Yesterday", "20 Dec", or "20 Dec 2025" for another year.
  static String _short(int? ms) {
    if (ms == null) return '';
    final t = DateTime.fromMillisecondsSinceEpoch(ms);
    final now = DateTime.now();
    final days = DateTime(now.year, now.month, now.day).difference(DateTime(t.year, t.month, t.day)).inDays;
    if (days == 0) return 'Today';
    if (days == 1) return 'Yesterday';
    const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return t.year == now.year ? '${t.day} ${m[t.month - 1]}' : '${t.day} ${m[t.month - 1]} ${t.year}';
  }
}

// ---- what the account page and the desktop menu both do ----

/// Leaves a school: asks first, then the school's data goes from this device.
Future<void> leaveSchool(BuildContext context, SchoolCtx s) async {
  final photos = waitingFiles(s.sync, mine: false);
  final ok = await confirm(
    context,
    title: 'Leave ${s.name}?',
    body: 'You lose access and its data is removed from this device. The school can invite you again.${photos == 0 ? '' : '\n\n${plural(photos, 'photo or file', 'photos and files')} on this device ${photos == 1 ? 'has' : 'have'} not reached the school yet. ${s.sync.online ? 'They are lost if you leave now.' : 'Without a connection they are lost if you leave now.'}'}',
    yes: 'Leave',
    danger: true,
  );
  if (!ok) return;
  try {
    await api.leave(s.id);
    await session.dropSchool(s.id);
    session.user.removeSchool(s.id);
    if (context.mounted) Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
    done('You left ${s.name}.');
  } on ApiError catch (e) {
    if (e.code == 'last_owner') {
      toast('You are the only owner of ${s.name}. Make someone else an owner first.', bad: true);
    } else {
      toastError(e);
    }
  } catch (e) {
    toastError(e);
  }
}

Future<void> exportMyData() async {
  try {
    await api.exportData();
    done('Your copy is ready. It was sent to your account email or WhatsApp.');
  } catch (e) {
    toastError(e);
  }
}

Future<void> deleteMyAccount(BuildContext context) async {
  final ok = await confirm(
    context,
    title: 'Delete your account?',
    body: 'You are signed out everywhere. Signing in again before the account is purged keeps it. Schools keep their own records.',
    yes: 'Send',
    danger: true,
  );
  if (!ok || !context.mounted) return;
  try {
    await api.deleteAccount();
  } catch (e) {
    return toastError(e);
  }
  if (!context.mounted) return;
  final done0 = await openForm(
    context,
    title: 'Confirm with the code',
    fields: [FieldSpec('code', 'Code sent on WhatsApp', type: FieldType.number, required: true)],
    submit: 'Delete',
    onSubmit: (v) async => api.confirmDelete(v.str('code')),
  );
  if (done0) await session.signOut();
}

/// Turns the app lock on (asking for a PIN where needed) or off.
Future<void> setAppLock(BuildContext context, bool on) async {
  if (on) {
    if (await AppLock.enable(context)) toast('App lock is on.');
  } else {
    AppLock.turnOff();
    toast('App lock is off.');
  }
}

Future<void> signOutAccount(BuildContext context) async {
  final waiting = session.waiting;
  final photos = waitingEverywhere(session.user);
  final ok = await confirm(
    context,
    title: 'Sign out?',
    body: waiting > 0 || photos > 0
        ? '${[if (waiting > 0) '$waiting changes', if (photos > 0) plural(photos, 'photo or file', 'photos and files')].join(' and ')} ${waiting + photos == 1 ? 'has' : 'have'} not reached the school yet. We try to send ${waiting + photos == 1 ? 'it' : 'them'} first; anything still waiting is lost. School data is removed from this device.'
        : 'School data is removed from this device. Sign in again with a code.',
    yes: 'Logout',
    danger: true,
  );
  if (!ok) return;
  if (context.mounted) Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
  await flushFiles(session.user, const Duration(seconds: 8));
  await session.signOut();
}
