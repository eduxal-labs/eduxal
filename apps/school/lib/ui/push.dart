// Push notifications through Firebase Cloud Messaging (Android and iOS), for news while the app
// is closed. The school sends them (services school: FCM v1) to the token this device registers on
// its session: PATCH /account/sessions/current {push, mute}. Off when the build has no Firebase
// settings (env.dart FCM_*); then only device notifications from sync run (device_notify.dart).
// Firebase is set up here from those settings, so no google-services.json or plist is needed.

import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../api.dart';
import '../env.dart';
import '../session.dart' show session;
import 'device_notify.dart';
import 'notifications.dart' show notifyKinds;

abstract final class Push {
  static bool _started = false;

  static bool get configured {
    if (kIsWeb || demoMode || fcmProject.isEmpty || fcmSender.isEmpty || fcmApiKey.isEmpty) return false;
    if (Platform.isAndroid) return fcmAppAndroid.isNotEmpty;
    if (Platform.isIOS) return fcmAppIos.isNotEmpty;
    return false;
  }

  /// After sign-in: register this device for push. Safe to call more than once.
  static Future<void> start() async {
    if (_started || !configured) return;
    _started = true;
    try {
      await Firebase.initializeApp(
        options: FirebaseOptions(apiKey: fcmApiKey, appId: Platform.isIOS ? fcmAppIos : fcmAppAndroid, messagingSenderId: fcmSender, projectId: fcmProject),
      );
      final m = FirebaseMessaging.instance;
      await m.requestPermission();
      final token = await m.getToken();
      if (token != null) await _register(token);
      m.onTokenRefresh.listen((t) => unawaited(_register(t)));
      FirebaseMessaging.onMessageOpenedApp.listen(_opened);
      final first = await m.getInitialMessage();
      if (first != null) _opened(first);
    } catch (e) {
      _started = false;
      debugPrint('push unavailable: $e');
    }
  }

  static void _opened(RemoteMessage m) {
    final school = m.data['school'];
    if (school is String && school.length == 24) DeviceNotify.opened.value = school;
  }

  static List<String> get _muted => [for (final k in notifyKinds) if (session.user.get('mute:${k.$1}') != null) k.$1];

  static Future<void> _register(String token) async {
    final mute = _muted;
    final sent = '$token|${mute.join(',')}';
    if (session.user.get('push:sent') == sent) return;
    try {
      await api.setPush(token, mute: mute);
      session.user.put('push:sent', sent);
      session.user.put('push:token', token);
    } catch (_) {
      // sent again on the next start
    }
  }

  /// The kinds turned off on this device changed: tell the server, so it stops sending them.
  static Future<void> muteChanged() async {
    final token = session.user.get('push:token');
    if (token != null) await _register(token);
  }
}
