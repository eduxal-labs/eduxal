// App lock (requirements section 5): off by default, turned on in Account > Preferences. Phones
// (and Windows Hello, Touch ID) use the device's own fingerprint, face or screen lock; desktops
// without one use an app PIN. The app locks when it opens and when it comes back after two
// minutes away. The PIN is kept on this device only, salted and hashed. School files are not
// encrypted by it: the lock stops someone who picks up an unlocked device from opening Eduxal.

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../env.dart';
import '../screens/file_queue.dart' show flushFiles, waitingEverywhere;
import '../session.dart';
import 'kit.dart';

abstract final class AppLock {
  static final _auth = LocalAuthentication();

  static bool get on => session.user.get('lock:on') != null;
  static bool get usesPin => session.user.get('lock:pin') != null;

  /// The device can check the person itself (fingerprint, face, screen lock, Windows Hello).
  static Future<bool> deviceCan() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false; // Linux, or no plugin on this platform: use a PIN
    }
  }

  static Future<bool> deviceCheck(String why) async {
    try {
      return await _auth.authenticate(localizedReason: why, persistAcrossBackgrounding: true);
    } catch (_) {
      return false;
    }
  }

  static String _hash(String salt, String pin) => sha256.convert(utf8.encode('$salt:$pin')).toString();

  static void setPin(String pin) {
    final salt = base64Url.encode(List<int>.generate(16, (_) => Random.secure().nextInt(256)));
    session.user.put('lock:pin', '$salt:${_hash(salt, pin)}');
    session.user.put('lock:on', '1');
  }

  static bool pinOk(String pin) {
    final v = session.user.get('lock:pin');
    if (v == null) return false;
    final i = v.indexOf(':');
    return _hash(v.substring(0, i), pin) == v.substring(i + 1);
  }

  static void turnOnDevice() {
    session.user.put('lock:pin', null);
    session.user.put('lock:on', '1');
  }

  static void turnOff() {
    session.user.put('lock:on', null);
    session.user.put('lock:pin', null);
  }

  /// Turns the lock on from Account: the device check where there is one, else a new PIN.
  static Future<bool> enable(BuildContext context) async {
    if (await deviceCan()) {
      if (!await deviceCheck('Confirm it is you to turn on App lock')) return false;
      turnOnDevice();
      return true;
    }
    if (!context.mounted) return false;
    final pin = await _newPin(context);
    if (pin == null) return false;
    setPin(pin);
    return true;
  }

  static Future<String?> _newPin(BuildContext context) => openSheet<String>(context, title: 'Choose an app PIN', builder: (c) => const _NewPin());
}

class _NewPin extends StatefulWidget {
  const _NewPin();
  @override
  State<_NewPin> createState() => _NewPinState();
}

class _NewPinState extends State<_NewPin> {
  final _a = TextEditingController(), _b = TextEditingController();
  String? _error;

  void _save() {
    final a = _a.text.trim(), b = _b.text.trim();
    if (!RegExp(r'^\d{4,8}$').hasMatch(a)) return setState(() => _error = 'Use 4 to 8 digits.');
    if (a != b) return setState(() => _error = 'The two PINs are different.');
    Navigator.of(context).pop(a);
  }

  @override
  Widget build(BuildContext context) {
    InputDecoration dec(String label) => InputDecoration(labelText: label, counterText: '');
    final digits = [FilteringTextInputFormatter.digitsOnly];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('You type it each time Eduxal opens on this computer. It is kept on this device only.', style: Ex.text(size: 13.5, color: kMuted, height: 1.4)),
        const SizedBox(height: 14),
        ExTextField(controller: _a, autofocus: true, obscureText: true, keyboardType: TextInputType.number, maxLength: 8, inputFormatters: digits, decoration: dec('PIN')),
        const SizedBox(height: 10),
        ExTextField(
          controller: _b,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: 8,
          inputFormatters: digits,
          decoration: dec('PIN again'),
          onSubmitted: (_) => _save(),
        ),
        if (_error != null) ...[const SizedBox(height: 8), Text(_error!, style: Ex.text(size: 13, color: Ex.redInk))],
        const SizedBox(height: 16),
        SizedBox(
          height: 50,
          child: FilledButton(onPressed: _save, child: const Text('Enable')),
        ),
      ],
    );
  }
}

/// Wraps the signed-in app: shows the lock screen while locked.
class LockGate extends StatefulWidget {
  const LockGate({super.key, required this.child});
  final Widget child;
  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> with WidgetsBindingObserver {
  late bool _locked = AppLock.on && !demoMode;
  DateTime? _away;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_locked && !AppLock.usesPin) WidgetsBinding.instance.addPostFrameCallback((_) => _device());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!AppLock.on || demoMode) return;
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) _away ??= DateTime.now();
    if (state == AppLifecycleState.resumed) {
      final away = _away;
      _away = null;
      if (away != null && DateTime.now().difference(away) > const Duration(minutes: 2) && !_locked) {
        setState(() => _locked = true);
        if (!AppLock.usesPin) _device();
      }
    }
  }

  Future<void> _device() async {
    if (await AppLock.deviceCheck('Unlock Eduxal') && mounted) setState(() => _locked = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!_locked) return widget.child;
    return _LockScreen(pin: AppLock.usesPin, onUnlocked: () => setState(() => _locked = false), onDevice: _device);
  }
}

class _LockScreen extends StatefulWidget {
  const _LockScreen({required this.pin, required this.onUnlocked, required this.onDevice});
  final bool pin;
  final VoidCallback onUnlocked;
  final VoidCallback onDevice;
  @override
  State<_LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<_LockScreen> {
  final _c = TextEditingController();
  final _focus = FocusNode();
  String? _error;
  int _tries = 0;

  void _check() {
    if (AppLock.pinOk(_c.text.trim())) return widget.onUnlocked();
    _tries++;
    _c.clear();
    _focus.requestFocus();
    setState(() => _error = _tries >= 5 ? 'Wrong PIN. Forgot it? Sign out from this screen and sign in again with your phone.' : 'Wrong PIN.');
  }

  Future<void> _signOut() async {
    final photos = waitingEverywhere(session.user);
    final ok = await confirm(
      context,
      title: 'Sign out of Eduxal?',
      body: 'This removes your schools from this device. Sign in again with your phone number to get them back.${photos == 0 ? '' : '\n\n${plural(photos, 'photo or file', 'photos and files')} on this device ${photos == 1 ? 'has' : 'have'} not reached the school yet and ${photos == 1 ? 'is' : 'are'} lost if you sign out now.'}',
      yes: 'Logout',
      danger: true,
    );
    if (ok) {
      AppLock.turnOff();
      await flushFiles(session.user, const Duration(seconds: 8));
      await session.signOut();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: Image.asset('assets/logo.png', package: 'eduxal_core', width: 64, height: 64)),
                const SizedBox(height: 20),
                Text(
                  'Eduxal is locked',
                  textAlign: TextAlign.center,
                  style: Ex.heading(size: 24, weight: FontWeight.w800),
                ),
                const SizedBox(height: 18),
                if (widget.pin) ...[
                  ExTextField(
                    controller: _c,
                    focusNode: _focus,
                    autofocus: true,
                    obscureText: true,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    maxLength: 8,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(hintText: 'App PIN', counterText: ''),
                    onSubmitted: (_) => _check(),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: Ex.text(size: 13, color: Ex.redInk, height: 1.4),
                    ),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 50,
                    child: FilledButton(onPressed: _check, child: const Text('Unlock')),
                  ),
                ] else
                  SizedBox(
                    height: 50,
                    child: FilledButton.icon(onPressed: widget.onDevice, icon: const Icon(LucideIcons.fingerprint), label: const Text('Unlock')),
                  ),
                const SizedBox(height: 8),
                TextButton(onPressed: _signOut, child: const Text('Logout')),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
