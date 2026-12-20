// Account: profile, sync state and what waits to sync, what you can do at this school (resources
// with action icons, the same display as role editing), devices, notification and language
// settings, and the account actions (change phone, leave a school, copy of your data, delete,
// sign out). Phone: full screen. Desktop: side panel.

import 'package:eduxal_core/eduxal_core.dart' hide Icons;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:url_launcher/url_launcher.dart';
import 'package:eduxal_school/ui/icons.dart';

import '../api.dart';
import '../data/access.dart';
import '../data/catalogue.dart';
import '../data/ids.dart';
import '../session.dart';
import '../sync/school.dart';
import '../screens/office_a_common.dart' show actionKey, cap, resourceLabel, tableIcon;
import 'kit.dart';
import 'summary.dart' show streamName;
import 'scope.dart';

Future<void> openAccount(BuildContext context, {SchoolCtx? school}) {
  Widget body(BuildContext c) => school == null ? const AccountBody() : School(ctx: school, child: AccountBody(school: school));
  // a full page on every screen size (Geek: no sheet), centred and readable on wide screens
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute(
      builder: (c) => Scaffold(
        appBar: AppBar(title: const Text('Your account')),
        body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: body(c))),
      ),
    ),
  );
}

class AccountBody extends StatefulWidget {
  const AccountBody({super.key, this.school});
  final SchoolCtx? school;
  @override
  State<AccountBody> createState() => _AccountBodyState();
}

class _AccountBodyState extends State<AccountBody> {
  List<Json>? _sessions;

  @override
  void initState() {
    super.initState();
    api.sessions().then((s) {
      if (mounted) setState(() => _sessions = s);
    }, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    final a = session.account;
    final schools = session.user.schools().where((s) => s['membership'] == 1).toList();
    final sch = widget.school;
    return ListenableBuilder(
      listenable: Listenable.merge([session, ...session.openSchools]),
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Row(
            children: [
              Initials(name: a.str('name').isEmpty ? '?' : a.str('name'), size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.str('name'), style: Ex.heading(size: 20)),
                    Text(a.str('phone'), style: Ex.text(size: 14, color: kMuted)),
                    if (a.str('email').isNotEmpty) Text(a.str('email'), style: Ex.text(size: 14, color: kMuted)),
                  ],
                ),
              ),
              TextButton(onPressed: _editProfile, child: const Text('Edit')),
            ],
          ),
          Group(
            title: 'Sync',
            children: [
              for (final s in schools)
                _SyncRow(sync: session.school(s['id'] as String), name: s['name'] as String),
            ],
            empty: 'No schools on this device yet.',
          ),
          if (sch != null) _CanDo(ctx: sch),
          Group(
            title: 'Devices',
            children: [
              if (_sessions == null)
                const Padding(padding: EdgeInsets.all(16), child: LinearProgressIndicator())
              else
                for (final d in _sessions!)
                  Item(
                    icon: Icons.devices_other,
                    title: d.str('name').isEmpty ? 'A device' : d.str('name'),
                    meta: d['current'] == true ? 'This device' : 'Last used ${ago(d['used'] as int? ?? d['created'] as int?)}',
                    action: d['current'] == true ? null : 'Sign out',
                    onAction: () => _revoke(d),
                  ),
            ],
          ),
          Group(
            title: 'Settings',
            children: [
              Item(icon: Icons.notifications_none, title: 'Notifications', meta: 'Fees, attendance, results, notices and sick-bay visits', onTap: () => toast('Notification choices are set per kind on each device.')),
              Item(icon: Icons.translate, title: 'Language', meta: 'English', onTap: () => toast('More languages are coming.')),
              Item(icon: Icons.phone_iphone, title: 'Change phone number', meta: 'A code goes to the new number', onTap: _changePhone),
              Item(icon: Icons.gavel_outlined, title: 'Terms and privacy', meta: a['terms'] == null ? 'eduxal.com/terms' : 'Accepted ${date(a['terms'] as int?)}', onTap: () => launchUrl(Uri.parse('https://eduxal.com/terms'))),
            ],
          ),
          Group(
            title: 'Your data',
            children: [
              if (sch != null) Item(icon: Icons.logout, title: 'Leave ${sch.name}', meta: 'Its data is removed from this device', tint: Tint.red, onTap: () => _leave(sch)),
              Item(icon: Icons.download_outlined, title: 'Get a copy of your data', meta: 'Your account, sessions and memberships', onTap: _export),
              Item(icon: Icons.delete_outline, title: 'Delete your account', tint: Tint.red, meta: 'Schools keep their records of your children', onTap: _delete),
            ],
          ),
          const SizedBox(height: 22),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50), foregroundColor: Ex.redInk),
            onPressed: _signOut,
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
          ),
        ],
      ),
    );
  }

  Future<void> _editProfile() async {
    final a = session.account;
    final ok = await openForm(
      context,
      title: 'Your profile',
      fields: [
        FieldSpec('name', 'Full name', value: a.str('name'), required: true),
        FieldSpec('email', 'Email (optional)', type: FieldType.email, value: a.str('email')),
      ],
      submit: 'Update',
      onSubmit: (v) async {
        final r = await api.updateAccount(name: v.str('name'), email: v.str('email').isEmpty ? null : v.str('email'));
        session.setAccount(r);
      },
    );
    if (ok) done('Profile updated.');
  }

  Future<void> _revoke(Json d) async {
    final ok = await confirm(context, title: 'Sign out ${d.str('name')}?', body: 'That device will need a new code to sign in again. Work it has not sent yet stays on it.', yes: 'Sign out', danger: true);
    if (!ok) return;
    try {
      await api.revokeSession(d.str('id'));
      setState(() => _sessions?.remove(d));
      done('Device signed out.');
    } catch (e) {
      toastError(e);
    }
  }

  Future<void> _changePhone() async {
    String phone = '';
    final sent = await openForm(
      context,
      title: 'Change phone number',
      fields: [FieldSpec('phone', 'New number with country code', type: FieldType.tel, placeholder: '+254712345678', required: true)],
      submit: 'Send code',
      onSubmit: (v) async {
        phone = v.str('phone');
        await api.changePhone(phone);
      },
    );
    if (!sent || !mounted) return;
    final ok = await openForm(
      context,
      title: 'Enter the code',
      fields: [FieldSpec('code', 'Code sent on WhatsApp to $phone', type: FieldType.number, required: true)],
      submit: 'Change number',
      onSubmit: (v) async {
        final r = await api.verifyPhone(phone, v.str('code'));
        session.setAccount(r);
      },
    );
    if (ok) done('Your number is now $phone.');
  }

  Future<void> _leave(SchoolCtx s) async {
    final ok = await confirm(context, title: 'Leave ${s.name}?', body: 'You lose access and its data is removed from this device. The school can invite you again.', yes: 'Leave', danger: true);
    if (!ok) return;
    try {
      await api.leave(s.id);
      await session.dropSchool(s.id);
      session.user.removeSchool(s.id);
      if (mounted) Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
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

  Future<void> _export() async {
    try {
      await api.exportData();
      done('Your copy is ready. It was sent to your account email or WhatsApp.');
    } catch (e) {
      toastError(e);
    }
  }

  Future<void> _delete() async {
    final ok = await confirm(
      context,
      title: 'Delete your account?',
      body: 'You are signed out everywhere. Signing in again before the account is purged keeps it. Schools keep their own records.',
      yes: 'Send code',
      danger: true,
    );
    if (!ok || !mounted) return;
    try {
      await api.deleteAccount();
    } catch (e) {
      return toastError(e);
    }
    if (!mounted) return;
    final done0 = await openForm(
      context,
      title: 'Confirm with the code',
      fields: [FieldSpec('code', 'Code sent on WhatsApp', type: FieldType.number, required: true)],
      submit: 'Delete my account',
      onSubmit: (v) async => api.confirmDelete(v.str('code')),
    );
    if (done0) await session.signOut();
  }

  Future<void> _signOut() async {
    final waiting = session.waiting;
    final ok = await confirm(
      context,
      title: 'Sign out?',
      body: waiting > 0
          ? '$waiting changes have not reached the school yet. We try to send them first; anything still waiting is lost. School data is removed from this device.'
          : 'School data is removed from this device. Sign in again with a code.',
      yes: 'Sign out',
      danger: true,
    );
    if (!ok) return;
    if (mounted) Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
    await session.signOut();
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
      icon: off ? Icons.cloud_off : Icons.cloud_done_outlined,
      tint: off ? Tint.amber : Tint.teal,
      title: name,
      meta: off ? (w > 0 ? '$w changes saved on this device, waiting to send' : 'Offline, nothing waiting') : (w > 0 ? 'Sending $w changes…' : 'Up to date'),
      action: 'Sync now',
      onAction: () {
        sync.syncNow();
        if (sync.link == Link.offline) toast('You are offline. Everything is saved and sends when you are back online.');
      },
    );
  }
}

/// What you can do at this school: each resource you hold something on, with its action icons (the
/// same icons as the role editor); the tooltip says where ("whole school", "only in classes and
/// subjects they teach"). Lines whose condition does not hold for you are left out.
class _CanDo extends StatelessWidget {
  const _CanDo({required this.ctx});
  final SchoolCtx ctx;
  @override
  Widget build(BuildContext context) {
    final a = ctx.access;
    final cat = Catalogue.current!;
    if (a.owner) {
      return Group(title: 'What you can do here', children: [Item(icon: Icons.verified_user_outlined, tint: Tint.teal, title: 'Everything at ${ctx.name}', meta: 'You are an owner')]);
    }
    final byRes = <int, Map<int, Set<String>>>{}; // resource -> action -> places
    for (final g in a.grants) {
      if (!a.applies(g)) continue;
      byRes.putIfAbsent(g.resource, () => {}).putIfAbsent(g.action, () => {}).add(_place(ctx, g, cat));
    }
    final rows = <Widget>[];
    for (final e in byRes.entries) {
      final r = cat.id(e.key);
      if (r == null) continue;
      rows.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(tableIcon(r.table), size: 19, color: kMuted),
                  const SizedBox(width: 8),
                  Text(resourceLabel(r.table), style: Ex.text(size: 14.5, weight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final act in e.value.entries)
                    ActionBadge(
                      action: r.actionId(act.key) == null ? 'action ${act.key}' : actionKey(r.actionId(act.key)!),
                      resource: r.table,
                      tooltip: '${r.actionId(act.key)?.label ?? 'Action'} · ${_you(act.value.join(', '))}',
                      guarded: !act.value.contains('whole school'),
                    ),
                ],
              ),
              if ({for (final p in e.value.values) ...p}.difference({'whole school'}) case final where when where.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(cap(_you(where.join('; '))), style: Ex.text(size: 12.5, color: kMuted)),
                ),
            ],
          ),
        ),
      );
    }
    return Group(title: 'What you can do here', empty: 'Nothing beyond reading notices and the timetable.', children: rows);
  }

  /// The catalogue's words are about a holder ("they teach"); here they are about you.
  static String _you(String t) => t.replaceAll(RegExp(r'\bthey are\b'), 'you are').replaceAll(RegExp(r'\bthey\b'), 'you').replaceAll(RegExp(r'\btheir\b'), 'your');

  String _place(SchoolCtx s, Grant g, Catalogue cat) {
    final limits = cat.limitWords(g.rule, g.guard, path: g.path);
    final o = g.object == null ? null : bytesOf(g.object!);
    final where = switch (g.scope) {
      Scope.school => 'whole school',
      Scope.stream => g.object == null ? 'a class' : streamName(s.db, g.object!),
      Scope.grade => (s.db.value('SELECT name FROM grades WHERE id = ?', [o]) as String?) ?? 'a grade',
      Scope.student => (s.db.value('SELECT name FROM students WHERE id = ?', [o]) as String?) ?? 'a student',
      Scope.department => (s.db.value('SELECT name FROM departments WHERE id = ?', [o]) as String?) ?? 'a department',
      _ => 'some places',
    };
    if (limits == null) return where;
    return g.scope == Scope.school ? limits : '$where, $limits';
  }
}
