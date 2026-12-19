// The signed-in person's own account, opened from the account menu as sheets (never a page):
// Profile (photo, name, email) and Sessions (devices signed in), as the web's AccountSheets.tsx. Permissions lives in permissions.dart.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../labels.dart';
import '../names.dart';
import '../session.dart';
import 'staff_shared.dart';

const _types = {'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'png': 'image/png', 'webp': 'image/webp'};

Future<void> openProfile(BuildContext context) => openModalSheet(context, title: 'Profile', builder: (c) => const _Profile());
Future<void> openSessions(BuildContext context) => openModalSheet(context, title: 'Sessions', builder: (c) => const _Sessions());

class _Profile extends StatefulWidget {
  const _Profile();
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
    final r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: _types.keys.toList(), withData: true);
    final f = r?.files.firstOrNull;
    if (f == null || f.bytes == null) return;
    final mime = _types[(f.extension ?? '').toLowerCase()];
    if (mime == null) return toast('Choose a JPEG, PNG or WebP image.', bad: true);
    if (f.size > 2 * 1024 * 1024) return toast('A photo can be at most 2 MB.', bad: true);
    setState(() => _uploading = true);
    try {
      final res = await api.uploadPhoto(f.bytes!, mime);
      forgetPhoto(session.account!.str('id'));
      session.setAccount({'photo': res['photo']});
      toast('Photo updated');
    } catch (e) {
      toastError(e);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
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
      return ListView(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
        children: [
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
        ],
      );
    },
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
