// The signed-in person's own account, opened from the account menu as sheets (never a page):
// Profile (name, email, photo) and My sessions (devices signed in). Permissions lives in permissions.dart.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../labels.dart';
import '../names.dart';
import '../session.dart';

const _types = {'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'png': 'image/png', 'webp': 'image/webp'};

Future<void> openProfile(BuildContext context) => openModalSheet(context, title: 'Profile', builder: (c) => const _Profile());
Future<void> openSessions(BuildContext context) => openModalSheet(context, title: 'My sessions', builder: (c) => const _Sessions());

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
      return ListView(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
        children: [
          Center(
            child: PersonAvatar(name: a?.str('name') ?? '?', id: a?.s('id'), photo: a?.n('photo'), size: 96),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Tip(icon: Icons.photo_camera_outlined, label: _uploading ? 'Uploading…' : 'Upload a photo', onPressed: _uploading ? null : _upload),
              if (a?.n('photo') != null) ...[
                const SizedBox(width: 8),
                Tip(icon: Icons.delete_outline, label: 'Remove photo', danger: true, onPressed: _removePhoto),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text('JPEG, PNG or WebP, up to 2 MB.', style: Ex.mutedSmall, textAlign: TextAlign.center),
          if (a?.obj('staff') != null) ...[
            const SizedBox(height: 4),
            Text('${a!.obj('staff')!.str('title')} at Eduxal', style: Ex.mutedSmall, textAlign: TextAlign.center),
          ],
          const SizedBox(height: 22),
          TextField(
            controller: _name,
            maxLength: 100,
            decoration: const InputDecoration(labelText: 'Name', counterText: ''),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _email,
            maxLength: 200,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email (optional)', counterText: ''),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _phone,
            readOnly: true,
            decoration: const InputDecoration(labelText: 'Phone', helperText: 'You sign in with this number. Change it in the Eduxal app.'),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(_error!, style: Ex.text(size: 14, color: Ex.redInk)),
            ),
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(onPressed: _saving || !_dirty ? null : _save, child: Text(_saving ? 'Updating…' : 'Update')),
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
    body: 'That device will need a new code to sign in.',
    action: 'Sign out device',
    run: () async {
      await api.revokeSession(s.str('id'));
      toast('Device signed out');
      if (mounted) setState(() => _reload++);
    },
  );

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
    children: [
      Text(
        'Devices signed in to your Eduxal account. A device you sign out needs a new WhatsApp code. To leave this device, use Sign out.',
        style: Ex.mutedSmall,
      ),
      const SizedBox(height: 8),
      Loads<List<Json>>(
        deps: _reload,
        load: api.sessions,
        loading: const Skeleton(rows: 2),
        builder: (context, list, _) {
          // This device first.
          final sorted = [...list]..sort((a, b) => (b.b('current') ? 1 : 0).compareTo(a.b('current') ? 1 : 0));
          return Column(
            children: [
              for (final s in sorted)
                LineTile(
                  leading: Icon(_deviceIcon(s.i('platform')), color: Ex.muted),
                  title: Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(s.str('name')),
                      if (s.b('current')) const ToneChip('This device', tone: Tone.ok),
                    ],
                  ),
                  subtitle: Text(
                    '${platformName[s.i('platform')] ?? 'Device'} · signed in ${ago(s.n('created'))} · ends ${dateTime(s.n('expires'))} if not used',
                  ),
                  // The current session ends with Sign out, not from here.
                  trailing: s.b('current') ? null : Tip(icon: Icons.logout, label: 'Sign this device out', onPressed: () => _revoke(s)),
                ),
              if (sorted.length == 1)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text('No other devices are signed in.', style: Ex.mutedSmall),
                ),
            ],
          );
        },
      ),
    ],
  );
}

IconData _deviceIcon(int platform) => switch (platform) {
  0 || 1 => Icons.smartphone_outlined,
  3 => Icons.desktop_windows_outlined,
  _ => Icons.language,
};
