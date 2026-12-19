// The signed-in person's own account: profile, photo, and the devices they are signed in on.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../labels.dart';
import '../names.dart';
import '../permissions.dart';
import '../route_args.dart';
import '../session.dart';

const _types = {'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'png': 'image/png', 'webp': 'image/webp'};

class AccountPage extends StatefulWidget {
  const AccountPage({super.key, this.args = const RouteArgs()});
  final RouteArgs args;
  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  late final _name = TextEditingController(text: session.account?.str('name'));
  late final _email = TextEditingController(text: session.account?.str('email'));
  final _sessionsKey = GlobalKey();
  bool _saving = false;
  bool _uploading = false;
  String? _error;
  int _reload = 0;

  @override
  void initState() {
    super.initState();
    // "My sessions" from the account menu scrolls to the list.
    if (widget.args.q('sessions') != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => Future.delayed(const Duration(milliseconds: 400), () {
          final c = _sessionsKey.currentContext;
          if (c != null && c.mounted) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 300));
        }),
      );
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final email = _email.text.trim();
    if (name.isEmpty) return setState(() => _error = 'Enter your name.');
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final u = await api.updateAccount(name: name, email: email.isEmpty ? null : email);
      session.setAccount(u);
      toast('Profile saved');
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

  void _revoke(Json s) {
    final current = s.b('current');
    confirmAction(
      context,
      title: current ? 'Sign out of this device?' : 'Sign out ${s.str('name')}?',
      body: current ? null : 'That device will need a new code to sign in.',
      action: 'Sign out',
      run: () async {
        if (current) return session.signOut();
        await api.revokeSession(s.str('id'));
        toast('Device signed out');
        if (mounted) setState(() => _reload++);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = session.account;
    final wide = isWide(context);
    final photo = Column(
      children: [
        PersonAvatar(name: a?.str('name') ?? '?', id: a?.s('id'), photo: a?.n('photo'), size: 96),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            Tip(icon: Icons.photo_camera_outlined, label: _uploading ? 'Uploading…' : 'Upload a photo', onPressed: _uploading ? null : _upload),
            if (a?.n('photo') != null) Tip(icon: Icons.delete_outline, label: 'Remove photo', danger: true, onPressed: _removePhoto),
          ],
        ),
        const SizedBox(height: 6),
        Text('JPEG, PNG or WebP, up to 2 MB.', style: Ex.mutedSmall, textAlign: TextAlign.center),
      ],
    );
    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
          controller: TextEditingController(text: a?.str('phone')),
          readOnly: true,
          decoration: const InputDecoration(labelText: 'Phone', helperText: 'You sign in with this number. Change it in the Eduxal app.'),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(_error!, style: Ex.text(size: 14, color: Ex.redInk)),
          ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Saving…' : 'Save profile')),
      ],
    );

    return SingleChildScrollView(
      child: PageBody(
        max: 860,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHead(title: 'Your profile', sub: a?.obj('staff') == null ? null : '${a!.obj('staff')!.str('title')} at Eduxal'),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 180, child: photo),
                  const SizedBox(width: 28),
                  Expanded(child: form),
                ],
              )
            else ...[
              Center(child: photo),
              const SizedBox(height: 20),
              form,
            ],
            SectionTitle('Your sessions', key: _sessionsKey, top: 34),
            Text('Devices signed in to your Eduxal account. Signing one out needs a new WhatsApp code there.', style: Ex.mutedSmall),
            const SizedBox(height: 8),
            Loads<List<Json>>(
              deps: _reload,
              load: api.sessions,
              loading: const Skeleton(rows: 2),
              builder: (context, list, _) => Column(
                children: [
                  for (final s in list)
                    LineTile(
                      leading: const Icon(Icons.devices_outlined, color: Ex.muted),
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
                      trailing: Tip(
                        icon: Icons.logout,
                        label: s.b('current') ? 'Sign out of this device' : 'Sign this device out',
                        onPressed: () => _revoke(s),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: () => openPermissions(context),
                  icon: const Icon(Icons.verified_user_outlined, size: 18),
                  label: const Text('Permissions'),
                ),
                OutlinedButton.icon(onPressed: session.signOut, icon: const Icon(Icons.logout, size: 18), label: const Text('Sign out')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
