// Home: the schools this user belongs to, read from the device so it opens offline.
// Invites on top (Accept / Decline), then schools (logo, roles in plain words, one badge, a
// note when changes wait to sync), then a hint for a missing school. A user with exactly one
// active school opens straight into it; the school name in its header comes back here.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../api.dart';
import '../data/db.dart';
import '../data/demo.dart';
import '../data/demo_online.dart' show demoOnline;
import '../env.dart';
import '../data/past.dart';
import '../online/join_page.dart';
import '../session.dart';
import 'past.dart';
import 'device_notify.dart';
import 'push.dart';
import '../sync/school.dart';
import 'account.dart';
import 'kit.dart';
import 'logo.dart';
import 'photo.dart' show MyPhoto;
import 'shell.dart';
import 'summary.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _autoOpened = false;

  @override
  void initState() {
    super.initState();
    DeviceNotify.opened.addListener(_fromNotification);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      DeviceNotify.askOnce().then((_) => Push.start());
      _fromNotification();
    });
  }

  @override
  void dispose() {
    DeviceNotify.opened.removeListener(_fromNotification);
    super.dispose();
  }

  /// A tapped notification: open its school (on top of whatever is open).
  void _fromNotification() {
    final id = DeviceNotify.opened.value;
    if (id == null || !mounted) return;
    DeviceNotify.opened.value = null;
    final row = session.user.school(id);
    if (row == null || row['membership'] != 1) return;
    _autoOpened = true;
    Navigator.of(context).popUntil((r) => r.isFirst);
    _open(row);
  }

  void _open(Rec s, {bool needs = false}) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchoolShell(schoolId: s['id'] as String, showNeeds: needs)));
  }

  @override
  Widget build(BuildContext context) {
    return Watch<List<Rec>>(
      db: session.user.db,
      tables: const {'schools', 'kv'},
      query: (_) => session.user.schools(),
      builder: (context, schools) {
        final active = schools.where((s) => s['membership'] == 1).toList();
        final invites = schools.where((s) => s['membership'] == 0).toList();
        if (!_autoOpened && startAt.isNotEmpty) {
          _autoOpened = true;
          final parts = startAt.split('/');
          final id = parts[0] == 'hillside'
              ? demoHillside
              : parts[0] == 'blank'
              ? demoBlank
              : parts[0] == 'fresh'
              ? demoFresh
              : parts[0] == 'sunrise'
              ? demoSunrise
              : parts[0] == 'online' || parts[0] == 'family'
              ? demoOnline
              : parts[0];
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => SchoolShell(schoolId: id, initialSection: parts.length > 1 ? parts[1] : null, initialScreen: parts.length > 2 ? parts.sublist(2).join('/') : null),
              ),
            );
          });
        }
        if (!_autoOpened && active.length == 1 && invites.isEmpty) {
          _autoOpened = true;
          final only = active.first;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && !session.school(only['id'] as String).downloading) _open(only);
          });
        }
        return Scaffold(
          appBar: AppBar(
            // logo at the left edge, the name centred in the whole bar (Geek)
            leadingWidth: 62,
            leading: Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: const Image(image: Ex.logo, width: 30, height: 30),
                ),
              ),
            ),
            centerTitle: true,
            title: Text('Eduxal', style: Ex.heading(size: 20, weight: FontWeight.w700)),
            actions: [
              ListenableBuilder(
                listenable: session,
                builder: (context, _) => IconButton(
                  tooltip: session.offline ? 'Your account · offline' : 'Your account',
                  onPressed: () => openAccount(context),
                  icon: Badge(isLabelVisible: session.offline, backgroundColor: Ex.amberInk, smallSize: 9, child: const MyPhoto(size: 32)),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: session.refresh,
            child: ListView(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 32 + MediaQuery.paddingOf(context).bottom),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ListenableBuilder(
                          listenable: session,
                          builder: (context, _) => session.offline
                              ? const Padding(
                                  padding: EdgeInsets.only(bottom: 12),
                                  child: Note('Offline. Your work is saved on this device and sends later.', tint: Tint.amber, icon: Icons.cloud_off),
                                )
                              : const SizedBox.shrink(),
                        ),
                        const StorageBar(),
                        Text('Your schools', style: Ex.heading(size: 22, weight: FontWeight.w600)),
                        const SizedBox(height: 14),
                        for (final i in invites) _Invite(row: i),
                        if (active.isEmpty && invites.isEmpty) const _NoSchools(),
                        if (active.isNotEmpty) CardList([for (final s in active) _SchoolRow(row: s, onOpen: () => _open(s), onNeeds: () => _open(s, needs: true))]),
                        OnlineSchoolCard(mine: {for (final s in schools) s['id'] as String}),
                        PastGroup(kids: pastKids(session.user)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// No schools and no invitations yet: what to do, with your number ready to give the school.
class _NoSchools extends StatelessWidget {
  const _NoSchools();
  @override
  Widget build(BuildContext context) {
    final phone = session.account.str('phone');
    Widget step(int n, String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: Ex.tealSoft, shape: BoxShape.circle),
            child: Text(
              '$n',
              style: Ex.text(size: 13, weight: FontWeight.w600, color: Ex.tealInk),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(text, style: Ex.text(size: 15, color: Ex.ink, height: 1.35)),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 18),
        const Center(child: _EmptyArt()),
        const SizedBox(height: 22),
        Text(
          'No schools yet',
          textAlign: TextAlign.center,
          style: Ex.heading(size: 21, weight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'When a school adds your number, its invitation shows up here and you join in one tap.',
            textAlign: TextAlign.center,
            style: Ex.text(size: 15, color: kMuted, height: 1.5),
          ),
        ),
        const SizedBox(height: 26),
        if (phone.isNotEmpty) ...[
          CardList([
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 6, 10),
              child: Row(
                children: [
                  const SizedBox(width: 24, child: Icon(LucideIcons.phone, size: 20, color: kBody)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Your number', style: Ex.text(size: 12.5, color: kMuted)),
                        Text(phone, style: Ex.text(size: 15.5, color: Ex.ink)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Copy your number',
                    icon: const Icon(LucideIcons.copy, size: 19),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: phone));
                      toast('Number copied.');
                    },
                  ),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 22),
        ],
        const Padding(padding: EdgeInsets.only(left: 6, bottom: 10), child: GroupTitle('How to join')),
        CardList([step(1, 'Give the school office your number'), step(2, 'Accept the invitation when it appears here'), step(3, 'The school opens, and keeps working offline')]),
        const SizedBox(height: 22),
        Center(
          child: TextButton.icon(
            onPressed: () async {
              await session.refresh();
              if (session.offline) toast('You are offline. Pull down to check again when you are back online.', bad: true);
            },
            icon: const Icon(LucideIcons.refreshCw, size: 17),
            label: const Text('Refresh'),
          ),
        ),
      ],
    );
  }
}

/// A school in a soft circle with an invitation landing on it: the empty home's picture.
class _EmptyArt extends StatelessWidget {
  const _EmptyArt();
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 150,
    height: 132,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 132,
          height: 132,
          decoration: BoxDecoration(shape: BoxShape.circle, color: Ex.tealSoft.withValues(alpha: 0.55)),
        ),
        Container(
          width: 96,
          height: 96,
          decoration: const BoxDecoration(shape: BoxShape.circle, color: Ex.tealSoft),
        ),
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: Ex.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [BoxShadow(color: Ex.ink.withValues(alpha: 0.08), blurRadius: 16, offset: const Offset(0, 6))],
          ),
          child: const Icon(LucideIcons.school, size: 30, color: Ex.tealInk),
        ),
        Positioned(
          right: 6,
          top: 14,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Ex.white,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Ex.ink.withValues(alpha: 0.08), blurRadius: 10, offset: const Offset(0, 3))],
            ),
            child: const Icon(LucideIcons.mail, size: 17, color: Ex.ink),
          ),
        ),
      ],
    ),
  );
}

/// One school's live summary: roles line, Needs-you count, waiting changes, first download.
class _Live extends StatelessWidget {
  const _Live({required this.id, required this.builder});
  final String id;
  final Widget Function(BuildContext, SchoolSync, SchoolSummary) builder;
  @override
  Widget build(BuildContext context) {
    final sync = session.school(id);
    return ListenableBuilder(
      listenable: sync,
      builder: (context, _) =>
          Watch<SchoolSummary>(db: sync.db, tables: const {}, query: (db) => SchoolSummary.of(sync, session.myId), builder: (context, sum) => builder(context, sync, sum)),
    );
  }
}

class _SchoolRow extends StatelessWidget {
  const _SchoolRow({required this.row, required this.onOpen, this.onNeeds});
  final Rec row;
  final VoidCallback onOpen;

  /// The red number: the school on Today, led to what needs the person.
  final VoidCallback? onNeeds;
  @override
  Widget build(BuildContext context) {
    final name = row['name'] as String;
    return _Live(
      id: row['id'] as String,
      builder: (context, sync, sum) => InkWell(
        onTap: sync.downloading ? null : onOpen,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              SchoolLogo(name: name, id: row['id'] as String, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            style: Ex.text(size: 15, weight: FontWeight.w500, height: 1.3),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isTest(row)) const Padding(padding: EdgeInsets.only(left: 6), child: TestBadge()),
                      ],
                    ),
                    const SizedBox(height: 1),
                    Text(
                      sync.downloading
                          ? 'Getting ready on this device…'
                          : sum.waiting > 0
                          ? '${sum.roles} · ${sum.waiting} waiting to sync'
                          : sum.roles,
                      style: Ex.text(size: 13, color: kMuted, height: 1.35),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (sync.downloading) ...[const SizedBox(height: 6), ClipRRect(borderRadius: BorderRadius.circular(4), child: const LinearProgressIndicator(minHeight: 3))],
                  ],
                ),
              ),
              if (sum.needs > 0 && !sync.downloading) ...[
                const SizedBox(width: 2),
                NeedsBadge(count: sum.needs, school: name, onTap: onNeeds),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The red number on a school in the schools list: a button that opens the school on Today and leads to what needs the person.
class NeedsBadge extends StatelessWidget {
  const NeedsBadge({super.key, required this.count, required this.school, this.onTap});
  final int count;
  final String school;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Tooltip(
    message: '$count need you',
    child: Semantics(
      button: true,
      excludeSemantics: true,
      label: count == 1 ? '1 thing needs you. Open $school on it' : '$count things need you. Open $school on them',
      onTap: onTap,
      child: InkResponse(
        key: const Key('schoolNeeds'),
        onTap: onTap,
        radius: 24,
        containedInkWell: false,
        child: Padding(
          // a bigger tap area than the small red number
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Container(
            constraints: const BoxConstraints(minWidth: 22),
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(color: Ex.red, borderRadius: BorderRadius.circular(999)),
            child: Text(
              '$count',
              textAlign: TextAlign.center,
              style: Ex.text(size: 12, weight: FontWeight.w600, color: Colors.white),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Invite extends StatefulWidget {
  const _Invite({required this.row});
  final Rec row;
  @override
  State<_Invite> createState() => _InviteState();
}

class _InviteState extends State<_Invite> {
  bool _busy = false;

  Future<void> _accept() async {
    setState(() => _busy = true);
    final id = widget.row['id'] as String;
    try {
      await api.accept(id);
      session.user.setMembership(id, 1);
      session.school(id).connect();
      done('You joined ${widget.row['name']}.');
    } catch (e) {
      if (e is ApiError) {
        if (e.status == 409) {
          await session.refresh();
          done('This invitation is no longer pending.');
        } else {
          toastError(e);
        }
      } else {
        // offline: queued, joins when online
        session.user.put('accept:$id', '1');
        done('Joining as soon as you are online.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _decline() async {
    final ok = await confirm(
      context,
      title: 'Decline the invitation?',
      body: '${widget.row['name']} will see that you declined. They can invite you again later.',
      yes: 'Decline',
      danger: true,
    );
    if (!ok) return;
    setState(() => _busy = true);
    try {
      await api.decline(widget.row['id'] as String);
      session.user.removeSchool(widget.row['id'] as String);
      done('Invitation declined.');
    } catch (e) {
      toastError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.row['name'] as String;
    final queued = session.user.get('accept:${widget.row['id']}') != null;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Ex.white,
        border: Border.all(color: Ex.teal, width: 1.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'NEW INVITATION',
            style: Ex.text(size: 12, weight: FontWeight.w700, color: Tint.teal.fg).copyWith(letterSpacing: 0.9),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              SchoolLogo(name: name, id: widget.row['id'] as String, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$name invited you', style: Ex.text(size: 15.5, weight: FontWeight.w700)),
                    Text(queued ? 'Joining as soon as you are online' : 'Nothing from the school reaches this device until you accept.', style: Ex.text(size: 13, color: kMuted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(onPressed: _busy || queued ? null : _decline, child: const Text('Decline')),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(onPressed: _busy || queued ? null : _accept, child: Text(queued ? 'Waiting…' : 'Accept')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
