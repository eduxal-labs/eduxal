// The signed-in person's own account: the Profile page (photo, name, email, then Sessions, Permissions
// and Sign out) and the Sessions sheet, as the web's AccountSheets.tsx. Permissions lives in permissions.dart.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../labels.dart';
import '../names.dart';
import '../permissions.dart';
import '../read_path.dart';
import '../session.dart';
import 'staff_shared.dart';

const _types = {'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'png': 'image/png', 'webp': 'image/webp'};

/// Profile is a page (/profile): the person at the top, their details, then Sessions, Permissions and Sign out.
/// Phones: a page. Wide screens: a side sheet (profile, then Sign out), opened from the account menu.
void openProfile(BuildContext context) {
  if (isWide(context)) {
    openModalSheet(context, title: 'Profile', builder: (c) => const _Profile(signOut: true));
  } else {
    context.go('/profile');
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context) {
    if (isWide(context)) {
      // The page is for phones; on a wide screen go home and open the sheet instead.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        final router = GoRouter.of(context);
        openProfile(context);
        router.go('/');
      });
      return const SizedBox.shrink();
    }
    return const _Profile(page: true);
  }
}
Future<void> openSessions(BuildContext context) => openModalSheet(context, title: 'Sessions', builder: (c) => const _Sessions());

class _Profile extends StatefulWidget {
  const _Profile({this.page = false, this.signOut = false});
  final bool page;

  /// The desktop sheet ends with a Sign out button.
  final bool signOut;
  @override
  State<_Profile> createState() => _ProfileState();
}

class _ProfileState extends State<_Profile> {
  late final _name = TextEditingController(text: session.account?.str('name'))..addListener(_changed);
  late final _email = TextEditingController(text: session.account?.str('email'))..addListener(_changed);
  late final _phone = TextEditingController(text: session.account?.str('phone'));
  bool _saving = false;
  bool _uploading = false;
  String? _error;

  void _changed() => setState(() => _error = null);

  /// Update is only active once something differs from what is saved.
  bool get _dirty => _name.text.trim() != (session.account?.str('name') ?? '') || _email.text.trim() != (session.account?.str('email') ?? '');

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final email = _email.text.trim();
    if (name.isEmpty) return setState(() => _error = 'Enter your name.');
    setState(() => _saving = true);
    try {
      final u = await api.updateAccount(name: name, email: email.isEmpty ? null : email);
      session.setAccount(u);
      toast('Profile updated');
    } catch (e) {
      setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _upload() async {
    // Phones use the system photo picker (no storage permission needed); desktops a file dialog.
    // The type is read from the file's first bytes, since picked files often have no usable extension.
    FilePickerResult? r;
    try {
      final phone = !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);
      r = phone
          ? await FilePicker.platform.pickFiles(type: FileType.image, withData: true)
          : await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: _types.keys.toList(), withData: true);
    } catch (e) {
      return toast('Could not open the file picker: $e', bad: true);
    }
    final f = r?.files.firstOrNull;
    if (f == null) return;
    final bytes = f.bytes ?? (f.path != null && !kIsWeb ? await readPath(f.path!) : null);
    if (bytes == null) return toast('Could not read that file.', bad: true);
    final mime = _sniff(bytes) ?? _types[(f.extension ?? '').toLowerCase()];
    if (mime == null) return toast('Choose a JPEG, PNG or WebP image.', bad: true);
    if (bytes.length > 2 * 1024 * 1024) return toast('A photo can be at most 2 MB.', bad: true);
    setState(() => _uploading = true);
    try {
      final res = await api.uploadPhoto(bytes, mime);
      forgetPhoto(session.account!.str('id'));
      session.setAccount({'photo': res['photo']});
      toast('Photo updated');
    } catch (e) {
      toastError(e);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  static String? _sniff(Uint8List b) {
    if (b.length > 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) return 'image/jpeg';
    if (b.length > 8 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) return 'image/png';
    if (b.length > 12 && String.fromCharCodes(b.sublist(0, 4)) == 'RIFF' && String.fromCharCodes(b.sublist(8, 12)) == 'WEBP') return 'image/webp';
    return null;
  }

  void _removePhoto() => confirmAction(
    context,
    title: 'Remove your photo?',
    action: 'Remove photo',
    run: () async {
      await api.deletePhoto();
      forgetPhoto(session.account!.str('id'));
      session.setAccount({'photo': null});
      toast('Photo removed');
    },
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) {
      final a = session.account;
      final staff = a?.obj('staff');
      Widget field(String label, TextEditingController c, {bool optional = false, bool readOnly = false, String? hint, int max = 100, TextInputType? type}) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text.rich(
            TextSpan(children: [TextSpan(text: label), if (optional) TextSpan(text: ' (optional)', style: Ex.text(size: 14, color: Ex.muted))]),
            style: Ex.text(size: 14, weight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          TextField(controller: c, readOnly: readOnly, maxLength: max, keyboardType: type, decoration: InputDecoration(counterText: '', fillColor: readOnly ? Ex.paper3 : null)),
          if (hint != null) ...[const SizedBox(height: 6), Text(hint, style: Ex.mutedSmall)],
        ],
      );
      final wide = isWide(context);
      final list = ListView(
        padding: widget.page ? EdgeInsets.fromLTRB(wide ? 32 : 16, wide ? 28 : 12, wide ? 32 : 16, 28) : const EdgeInsets.fromLTRB(22, 0, 22, 22),
        children: [
          if (widget.page && wide) const PageHead(title: 'Profile'),
          // Photo row: avatar, name, title, and small photo buttons, with a line under it.
          Container(
            padding: const EdgeInsets.only(bottom: 16),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Ex.line2))),
            child: Row(
              children: [
                PersonAvatar(name: a?.str('name') ?? '?', id: a?.s('id'), photo: a?.n('photo'), size: 72),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a?.str('name') ?? '', style: Ex.text(size: 15, weight: FontWeight.w600)),
                      const SizedBox(height: 3),
                      Text(staff != null ? '${staff.str('title')} at Eduxal' : 'Eduxal', style: Ex.mutedSmall),
                      const SizedBox(height: 7),
                      Row(
                        children: [
                          Tip(
                            icon: Icons.photo_camera_outlined,
                            size: 16,
                            label: _uploading ? 'Uploading…' : (a?.n('photo') != null ? 'Change photo' : 'Add a photo'),
                            onPressed: _uploading ? null : _upload,
                          ),
                          if (a?.n('photo') != null) ...[
                            const SizedBox(width: 6),
                            Tip(icon: Icons.delete_outline, size: 16, label: 'Remove photo', danger: true, onPressed: _removePhoto),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          field('Name', _name),
          const SizedBox(height: 14),
          field('Email', _email, optional: true, max: 200, type: TextInputType.emailAddress),
          const SizedBox(height: 14),
          field('Phone', _phone, readOnly: true, hint: 'You sign in with this number. Change it in the Eduxal app.'),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, size: 16, color: Ex.redInk),
                  const SizedBox(width: 6),
                  Expanded(child: Text(_error!, style: Ex.text(size: 14, color: Ex.redInk))),
                ],
              ),
            ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(onPressed: _saving || !_dirty || _name.text.trim().isEmpty ? null : _save, child: Text(_saving ? 'Updating…' : 'Update')),
          ),
          if (widget.signOut) ...[
            const SizedBox(height: 22),
            _signOut(),
          ],
          if (widget.page) ...[
            const SizedBox(height: 26),
            Container(
              decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Ex.line)),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _link(LucideIcons.smartphone, 'Sessions', 'Devices signed in to your account', () => openSessions(context)),
                  const Divider(height: 1, indent: 64, color: Ex.line2),
                  _link(LucideIcons.shield, 'Permissions', 'What your roles let you do', () => openPermissions(context)),
                  const Divider(height: 1, indent: 64, color: Ex.line2),
                  _link(
                    LucideIcons.download,
                    'Get the app',
                    'Console for Android, Windows and Linux',
                    () => launchUrl(Uri.parse('https://app.eduxal.com/downloads'), mode: LaunchMode.externalApplication),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _signOut(),
          ],
        ],
      );
      return widget.page ? Align(alignment: Alignment.topLeft, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: list)) : list;
    },
  );

  Widget _signOut() => OutlinedButton.icon(
    onPressed: () => session.signOut(),
    icon: const Icon(LucideIcons.logOut, size: 18),
    label: const Text('Sign out'),
    style: OutlinedButton.styleFrom(
      foregroundColor: Ex.redInk,
      side: const BorderSide(color: Ex.redSoft, width: 1.5),
      shape: const StadiumBorder(),
      minimumSize: const Size.fromHeight(46),
    ),
  );

  Widget _link(IconData icon, String title, String sub, VoidCallback onTap) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          RowIcon(icon, size: 36),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text(title, style: Ex.strong), const SizedBox(height: 2), Text(sub, style: Ex.mutedSmall)],
            ),
          ),
          const Icon(LucideIcons.chevronRight, size: 18, color: Ex.faint),
        ],
      ),
    ),
  );
}

class _Sessions extends StatefulWidget {
  const _Sessions();
  @override
  State<_Sessions> createState() => _SessionsState();
}

class _SessionsState extends State<_Sessions> {
  int _reload = 0;

  void _revoke(Json s) => confirmAction(
    context,
    title: 'Sign out ${s.str('name')}?',
    body: 'That device will need a new WhatsApp code to sign in.',
    action: 'Sign out device',
    run: () async {
      await api.revokeSession(s.str('id'));
      toast('${s.str('name')} signed out');
      if (mounted) setState(() => _reload++);
    },
  );

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
    children: [
      Text(
        'Devices signed in to your Eduxal account. To end this one, use Sign out.',
        style: Ex.mutedSmall,
      ),
      const SizedBox(height: 8),
      Loads<List<Json>>(
        deps: _reload,
        load: api.sessions,
        loading: const Skeleton(rows: 2),
        builder: (context, list, _) {
          // This device first.
          final sorted = [...list]..sort((a, b) {
            final c = (b.b('current') ? 1 : 0).compareTo(a.b('current') ? 1 : 0);
            return c != 0 ? c : b.i('created').compareTo(a.i('created'));
          });
          return Column(
            children: [
              for (final (i, s) in sorted.indexed)
                // As the web's .line-item: device tile, name and details, and a small sign-out button.
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(border: i == sorted.length - 1 ? null : const Border(bottom: BorderSide(color: Ex.line2))),
                  child: Row(
                    children: [
                      RowIcon(_deviceIcon(s.i('platform')), size: 36, tone: s.b('current') ? Tone.info : Tone.off),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [Text(s.str('name'), style: Ex.text(size: 15)), if (s.b('current')) const ToneChip('This device', tone: Tone.ok)],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${platformName[s.i('platform')] ?? 'Device'} · signed in ${ago(s.n('created'))} · ends ${dateTime(s.n('expires'))} if not used',
                              style: Ex.mutedSmall,
                            ),
                          ],
                        ),
                      ),
                      // The current session ends with Sign out, not from here.
                      if (!s.b('current')) ...[const SizedBox(width: 10), Tip(icon: Icons.logout, size: 16, label: 'Sign out ${s.str('name')}', onPressed: () => _revoke(s))],
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    ],
  );
}

// The web uses one phone-shaped device icon for every session.
IconData _deviceIcon(int platform) => LucideIcons.smartphone;
