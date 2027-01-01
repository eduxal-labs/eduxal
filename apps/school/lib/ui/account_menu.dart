// The account menu of wide screens: the profile tile at the bottom of the sidebar opens a small popover above it (not the account page)
// with the person's name, phone and the state of syncing, and a row for everything the account page holds: Profile, Permissions, Sessions,
// Security (app lock), Notifications, Language, Terms and privacy, a copy of your data, leaving this school, deleting the account and
// signing out. Each of the first ones opens as a modal sheet over the page. Keyboard: arrows move, Enter opens, Escape closes.
// Phones keep the avatar that opens the account page (account.dart), which has the same entries.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:url_launcher/url_launcher.dart';

import '../session.dart';
import '../sync/school.dart';
import 'account.dart';
import 'app_lock.dart';
import 'kit.dart';
import 'notifications.dart' show openNotificationKinds;
import 'photo.dart' show MyPhoto;
import 'scope.dart';

/// What the sync state says in a few words, and whether it needs a person's eye (offline, or work not sent yet).
({String text, bool trouble}) syncState(SchoolSync sync) => (
  text: switch (sync.link) {
    Link.live => sync.waiting > 0 ? 'Sending ${sync.waiting}…' : 'Up to date',
    Link.syncing => 'Syncing…',
    Link.connecting => 'Connecting…',
    Link.offline => sync.waiting > 0 ? 'Offline · ${sync.waiting} waiting' : 'Offline',
  },
  trouble: sync.link == Link.offline || sync.waiting > 0,
);

/// Opens the popover above [anchor] (the profile tile's place on screen).
Future<void> openAccountMenu(BuildContext context, Rect anchor, {required SchoolCtx school, required SchoolSync sync}) {
  final screen = MediaQuery.sizeOf(context);
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close the account menu',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 120),
    transitionBuilder: (c, a, _, child) => FadeTransition(opacity: a, child: child),
    pageBuilder: (c, _, _) => Stack(
      children: [
        Positioned(
          left: anchor.left + 10,
          bottom: screen.height - anchor.top + 6,
          width: 300,
          // a low window or large text: the menu keeps to the room above the tile and scrolls
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: (anchor.top - 14).clamp(120.0, double.infinity)),
            child: School(ctx: school, child: _AccountMenu(school: school, sync: sync, shellContext: context)),
          ),
        ),
      ],
    ),
  );
}

class _AccountMenu extends StatelessWidget {
  const _AccountMenu({required this.school, required this.sync, required this.shellContext});
  final SchoolCtx school;
  final SchoolSync sync;

  /// A context below the shell, for sheets to open on after the menu is gone.
  final BuildContext shellContext;

  Future<void> _then(BuildContext menu, Future<void> Function(BuildContext shell) open) async {
    Navigator.of(menu).pop();
    if (shellContext.mounted) await open(shellContext);
  }

  Future<void> _sheet(BuildContext menu, String title, Set<String> parts) =>
      _then(menu, (c) => openSheet<void>(c, title: title, builder: (_) => AccountBody(school: school, only: parts)));

  @override
  Widget build(BuildContext context) {
    final a = session.account;
    return Material(
      color: Ex.white,
      surfaceTintColor: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: kCardBorder)),
        child: ListenableBuilder(
          listenable: Listenable.merge([session, sync]),
          builder: (context, _) {
            final st = syncState(sync);
            return FocusScope(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                      child: Row(
                        children: [
                          const MyPhoto(size: 40),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(a.str('name'), maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.text(size: 15, weight: FontWeight.w600)),
                                Text(a.str('phone'), maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.text(size: 13, color: kMuted)),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    Icon(st.trouble ? LucideIcons.cloudOff : LucideIcons.cloudCheck, size: 14, color: st.trouble ? Tint.amber.fg : Tint.teal.fg),
                                    const SizedBox(width: 5),
                                    Flexible(child: Text(st.text, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.text(size: 12.5, weight: FontWeight.w600, color: st.trouble ? Tint.amber.fg : Tint.teal.fg))),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Tip(icon: LucideIcons.refreshCw, label: 'Sync now', size: 16, onPressed: sync.syncNow),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: kLine),
                    _Row(icon: LucideIcons.user, label: 'Profile', autofocus: true, onTap: () => _sheet(context, 'Profile', const {'photo', 'profile'})),
                    _Row(icon: LucideIcons.shieldCheck, label: 'Permissions', onTap: () => _then(context, (c) => openPermissions(c, school))),
                    _Row(icon: LucideIcons.laptop, label: 'Sessions', onTap: () => _sheet(context, 'Sessions', const {'sessions'})),
                    _Row(icon: LucideIcons.lock, label: 'Security', right: AppLock.on ? 'App lock on' : null, onTap: () => _sheet(context, 'Security', const {'lock'})),
                    _Row(icon: LucideIcons.bell, label: 'Notifications', onTap: () => _then(context, (c) => openNotificationKinds(c))),
                    _Row(icon: LucideIcons.languages, label: 'Language', right: 'English', onTap: () => toast('More languages are coming.')),
                    _Row(icon: LucideIcons.fileText, label: 'Terms and privacy', onTap: () => launchUrl(Uri.parse('https://eduxal.com/terms'))),
                    _Row(icon: LucideIcons.download, label: 'Get a copy of your data', onTap: () => _then(context, (_) => exportMyData())),
                    _Row(icon: LucideIcons.doorOpen, label: 'Leave ${school.name}', danger: true, onTap: () => _then(context, (c) => leaveSchool(c, school))),
                    _Row(icon: LucideIcons.trash2, label: 'Delete account', danger: true, onTap: () => _then(context, deleteMyAccount)),
                    const Divider(height: 1, color: kLine),
                    _Row(icon: LucideIcons.logOut, label: 'Sign out', onTap: () => _then(context, signOutAccount)),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, required this.onTap, this.right, this.danger = false, this.autofocus = false});
  final IconData icon;
  final String label;
  final String? right;
  final bool danger;
  final bool autofocus;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    autofocus: autofocus,
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 40),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Icon(icon, size: 18, color: danger ? Ex.redInk : kBody),
            const SizedBox(width: 12),
            Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.text(size: 14, color: danger ? Ex.redInk : Ex.ink))),
            if (right != null) Text(right!, style: Ex.text(size: 12.5, color: kMuted)),
          ],
        ),
      ),
    ),
  );
}

/// The profile tile at the bottom of the sidebar: photo, name and the state of syncing. Trouble (offline, work not sent) shows in amber, with a
/// dot on the photo, so it is seen without opening anything. Pressing it opens the account menu above it.
class AccountTile extends StatelessWidget {
  const AccountTile({super.key, required this.sync, this.compact = false});
  final SchoolSync sync;

  /// The sidebar is folded: only the picture.
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final name = session.account.str('name');
    return Builder(
      builder: (tileContext) => InkWell(
        onTap: () {
          final at = rectOf(tileContext);
          if (at == null) return;
          openAccountMenu(tileContext, at, school: School.of(tileContext), sync: sync);
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: ListenableBuilder(
            listenable: sync,
            builder: (context, _) {
              final st = syncState(sync);
              if (compact) return Center(child: ExHint(message: '$name · ${st.text}', child: Badge(isLabelVisible: st.trouble, backgroundColor: Ex.amberInk, smallSize: 10, child: const MyPhoto(size: 36))));
              return Row(
                children: [
                  Badge(isLabelVisible: st.trouble, backgroundColor: Ex.amberInk, smallSize: 10, child: const MyPhoto(size: 36)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: Ex.text(size: 14, weight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                        Text(st.text, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.text(size: 12, weight: st.trouble ? FontWeight.w600 : FontWeight.w400, color: st.trouble ? Tint.amber.fg : kMuted)),
                      ],
                    ),
                  ),
                  const Icon(LucideIcons.chevronsUpDown, size: 16, color: Ex.faint),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

