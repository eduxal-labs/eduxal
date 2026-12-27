// The signed-in person's own account: the Profile page (photo, name, email, then Sessions, Permissions
// and Sign out) and the Sessions sheet, as the web's AccountSheets.tsx. Permissions lives in permissions.dart.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../names.dart';
import '../permissions.dart';
import '../read_path.dart';
import '../offline/offline.dart';
import '../offline/settings.dart';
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
  bool _uploading = false;
  int? _sessions;

  @override
  void initState() {
    super.initState();
    _countSessions();
  }

  Future<void> _countSessions() async {
    try {
      final l = await api.sessions();
      if (mounted) setState(() => _sessions = l.length);
    } catch (_) {}
  }

  /// Edit one detail (name or email) in a small sheet.
  Future<void> _edit({required String title, required String label, required String value, bool optional = false, int max = 100, TextInputType? type}) async {
    final saved = await showSheet<bool>(
      context,
      (c) => _EditField(title: title, label: label, value: value, optional: optional, max: max, type: type, field: label == 'Name' ? 'name' : 'email'),
      maxWidth: 440,
    );
    if (saved == true) toast('Profile updated');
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
    action: 'Remove',
    run: () async {
      await api.deletePhoto();
      forgetPhoto(session.account!.str('id'));
      session.setAccount({'photo': null});
      toast('Photo removed');
    },
  );

  /// The camera badge: pick a photo straight away, or choose between change and remove when one is set.
  Future<void> _photo() async {
    if (_uploading) return;
    if (session.account?.n('photo') == null) return _upload();
    final pick = await showSheet<String>(context, (c) => const _PhotoChoice(), maxWidth: 400);
    if (pick == 'change') await _upload();
    if (pick == 'remove') _removePhoto();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) {
      final a = session.account;
      final staff = a?.obj('staff');
      final big = widget.page ? 104.0 : 92.0;
      final email = a?.s('email') ?? '';
      final list = ListView(
        padding: widget.page ? const EdgeInsets.fromLTRB(16, 18, 16, 32) : const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          // The person: a big photo with a camera badge, the name, and the phone under it.
          Center(
            child: SizedBox(
              width: big + 8,
              height: big + 8,
              child: Stack(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Ex.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: Ex.line),
                    ),
                    child: GestureDetector(
                      onTap: _photo,
                      child: PersonAvatar(name: a?.str('name') ?? '?', id: a?.s('id'), photo: a?.n('photo'), size: big - 2),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Tooltip(
                      message: a?.n('photo') != null ? 'Change photo' : 'Add a photo',
                      child: Material(
                        color: Ex.teal,
                        shape: const CircleBorder(side: BorderSide(color: Ex.white, width: 3)),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: _photo,
                          child: SizedBox(
                            width: 38,
                            height: 38,
                            child: _uploading
                                ? const Padding(
                                    padding: EdgeInsets.all(10),
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Ex.white),
                                  )
                                : const Icon(LucideIcons.camera, size: 18, color: Ex.white),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(a?.str('name') ?? '', textAlign: TextAlign.center, style: Ex.heading(size: 24)),
          const SizedBox(height: 4),
          Text(
            a?.str('phone') ?? '',
            textAlign: TextAlign.center,
            style: Ex.text(size: 15, color: Ex.muted),
          ),
          const Caps('Profile'),
          Group(
            children: [
              Entry(
                icon: LucideIcons.user,
                label: 'Name',
                title: a?.str('name') ?? '',
                onTap: () => _edit(title: 'Your name', label: 'Name', value: a?.str('name') ?? ''),
              ),
              Entry(
                icon: LucideIcons.mail,
                label: 'Email',
                title: email.isEmpty ? 'Add an email' : email,
                onTap: () => _edit(title: 'Your email', label: 'Email', value: email, optional: true, max: 200, type: TextInputType.emailAddress),
              ),
              Entry(icon: LucideIcons.phone, label: 'Phone', title: a?.str('phone') ?? ''),
              if (staff != null) Entry(icon: LucideIcons.briefcase, label: 'Job title', title: '${staff.str('title')} at Eduxal'),
            ],
          ),
          const Caps('Account'),
          Group(
            children: [
              Entry(
                icon: LucideIcons.laptop,
                title: 'Sessions',
                value: _sessions?.toString(),
                onTap: () async {
                  await openSessions(context);
                  _countSessions();
                },
              ),
              Entry(icon: LucideIcons.shield, title: 'Permissions', onTap: () => openPermissions(context)),
            ],
          ),
          if (ConsoleStore.persistent) ...const [Caps('Offline'), SaveOfflineGroup()],
          const SizedBox(height: 22),
          Group(
            children: [Entry(icon: LucideIcons.logOut, title: 'Sign out', danger: true, onTap: () => session.signOut())],
          ),
          const AppVersion(),
        ],
      );
      return widget.page
          ? Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: list),
            )
          : list;
    },
  );
}

/// Change photo or remove it.
class _PhotoChoice extends StatelessWidget {
  const _PhotoChoice();
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text('Your photo', style: Ex.heading(size: 20))),
            IconButton(tooltip: 'Close', onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close, size: 18)),
          ],
        ),
        const SizedBox(height: 12),
        Group(
          children: [
            Entry(icon: LucideIcons.imageUp, title: 'Choose a new photo', chevron: false, onTap: () => Navigator.of(context).pop('change')),
            Entry(icon: LucideIcons.trash2, title: 'Remove photo', danger: true, onTap: () => Navigator.of(context).pop('remove')),
          ],
        ),
      ],
    ),
  );
}

/// A small sheet that edits the name or the email.
class _EditField extends StatefulWidget {
  const _EditField({required this.title, required this.label, required this.value, required this.field, this.optional = false, this.max = 100, this.type});
  final String title;
  final String label;
  final String value;
  final String field;
  final bool optional;
  final int max;
  final TextInputType? type;
  @override
  State<_EditField> createState() => _EditFieldState();
}

class _EditFieldState extends State<_EditField> {
  late final _c = TextEditingController(text: widget.value)..addListener(() => setState(() => _error = null));
  bool _busy = false;
  String? _error;

  bool get _ok => (widget.optional || _c.text.trim().isNotEmpty) && _c.text.trim() != widget.value;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_ok || _busy) return;
    final v = _c.text.trim();
    if (widget.field == 'email' && v.isNotEmpty && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
      return setState(() => _error = 'That email does not look right.');
    }
    setState(() => _busy = true);
    try {
      final u = widget.field == 'name' ? await api.updateAccount(name: v) : await api.updateAccount(email: v.isEmpty ? null : v);
      session.setAccount(u);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() {
        _busy = false;
        _error = errorText(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(widget.title, style: Ex.heading(size: 20))),
            IconButton(tooltip: 'Close', onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close, size: 18)),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _c,
          autofocus: true,
          maxLength: widget.max,
          keyboardType: widget.type,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(counterText: '', hintText: widget.optional ? '${widget.label} (optional)' : widget.label),
          onSubmitted: (_) => _save(),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(
              children: [
                const Icon(Icons.error_outline, size: 16, color: Ex.redInk),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(_error!, style: Ex.text(size: 14, color: Ex.redInk)),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _ok && !_busy ? _save : null,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
          child: Text(_busy ? 'Saving…' : 'Save'),
        ),
      ],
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
    action: 'Logout',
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
      Text('Devices signed in to your Eduxal account. To end this one, use Sign out.', style: Ex.mutedSmall),
      const SizedBox(height: 8),
      Loads<List<Json>>(
        deps: _reload,
        load: api.sessions,
        loading: const Skeleton(rows: 2),
        builder: (context, list, _) {
          // This device first.
          final sorted = [...list]
            ..sort((a, b) {
              final c = (b.b('current') ? 1 : 0).compareTo(a.b('current') ? 1 : 0);
              return c != 0 ? c : b.i('created').compareTo(a.i('created'));
            });
          return Group(
            children: [for (final s in sorted) _SessionRow(s: s, onRevoke: () => _revoke(s))],
          );
        },
      ),
    ],
  );
}

/// One session on one line (device icon, name, "This device" or a short date, chevron); tap to see the details
/// and, for other devices, Sign out this device. As the customer app's SessionRow.
class _SessionRow extends StatefulWidget {
  const _SessionRow({required this.s, required this.onRevoke});
  final Json s;
  final VoidCallback onRevoke;
  @override
  State<_SessionRow> createState() => _SessionRowState();
}

class _SessionRowState extends State<_SessionRow> {
  bool _open = false;

  static String _name(String n) {
    final t = n.replaceFirst(RegExp(r'^(Eduxal|Console) on '), '').replaceFirst(RegExp(r'^Console \((web)\)$'), 'Web');
    return t.isEmpty ? 'Unknown device' : t;
  }

  static String _type(Json s) {
    final n = s.str('name').toLowerCase();
    return switch (s.i('platform')) {
      0 => 'Android',
      1 => 'iPhone or iPad',
      2 => 'Web browser',
      _ => n.contains('linux') ? 'Linux' : (n.contains('mac') ? 'Mac' : 'Windows'),
    };
  }

  static IconData _icon(int platform) => switch (platform) {
    0 || 1 => LucideIcons.smartphone,
    2 => LucideIcons.globe,
    _ => LucideIcons.laptop,
  };

  static String _short(int? ms) {
    if (ms == null || ms == 0) return '';
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    final now = DateTime.now();
    final day = DateTime(d.year, d.month, d.day);
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return d.year == now.year ? '${d.day} ${m[d.month - 1]}' : '${d.day} ${m[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final current = s.b('current');
    Widget pair(String label, String value) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84,
            child: Text(label, style: Ex.text(size: 14, color: Ex.muted)),
          ),
          Expanded(child: Text(value, style: Ex.text(size: 14))),
        ],
      ),
    );
    return Material(
      color: _open ? Ex.paper : Colors.transparent,
      child: InkWell(
        onTap: () => setState(() => _open = !_open),
        hoverColor: Ex.paper,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  SizedBox(width: 28, child: Icon(_icon(s.i('platform')), size: 20, color: current ? Ex.tealInk : Ex.muted)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _name(s.str('name')),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Ex.text(size: 15.5, weight: FontWeight.w500),
                    ),
                  ),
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
                              Text(
                                'This device',
                                style: Ex.text(size: 13, weight: FontWeight.w600, color: Ex.tealInk),
                              ),
                            ],
                          )
                        : Text(
                            _short(s.n('created')),
                            textAlign: TextAlign.right,
                            style: Ex.text(size: 13, color: Ex.muted),
                          ),
                  ),
                  const SizedBox(width: 6),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(LucideIcons.chevronDown, size: 18, color: Ex.faint),
                  ),
                ],
              ),
              if (_open)
                Padding(
                  padding: const EdgeInsets.only(left: 40, top: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      pair('Type', _type(s)),
                      pair('Signed in', dateTime(s.n('created'))),
                      pair('Expires', date(s.n('expires'))),
                      if (!current) ...[
                        const SizedBox(height: 10),
                        TextButton.icon(
                          onPressed: widget.onRevoke,
                          icon: const Icon(LucideIcons.logOut, size: 16),
                          label: const Text('Logout'),
                          style: TextButton.styleFrom(foregroundColor: Ex.redInk, backgroundColor: Ex.redSoft, shape: const StadiumBorder()),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
