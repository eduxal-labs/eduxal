// Notifications on the device. Two sources:
//   1. Synced changes: when a school's rows arrive while the app runs (desktop windows stay open,
//      phones in the background until the system stops the app), new Updates of the kinds the
//      user keeps on become system notifications. Works on every platform, no push service.
//   2. Push (lib/ui/push.dart): when the app is not running, the school sends through FCM.
// Tapping either opens that school. The first notification permission prompt is asked once, after
// sign-in (Android 13+, iOS, macOS).

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../data/access.dart';
import '../data/catalogue.dart';
import '../env.dart';
import '../session.dart' show session;
import '../sync/school.dart';
import 'notifications.dart' show kindOf;
import 'today_items.dart' show computeToday;

abstract final class DeviceNotify {
  static final _p = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  /// A school to open, set when a notification is tapped (the schools list listens).
  static final opened = ValueNotifier<String?>(null);

  static const _android = AndroidNotificationDetails('updates', 'Updates', channelDescription: 'Marks, fees, attendance, notices and other news from your schools', importance: Importance.high, priority: Priority.high);
  static const details = NotificationDetails(android: _android, iOS: DarwinNotificationDetails(), macOS: DarwinNotificationDetails());

  static Future<void> init() async {
    if (kIsWeb || demoMode || _ready) return;
    try {
      await _p.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
          macOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
          linux: LinuxInitializationSettings(defaultActionName: 'Open'),
          windows: WindowsInitializationSettings(appName: 'Eduxal', appUserModelId: 'Eduxal.School', guid: '6f1b2c47-0d3e-4a59-9a8b-2e4c5d6f7a81'),
        ),
        onDidReceiveNotificationResponse: (r) => _open(r.payload),
      );
      _ready = true;
      if (Platform.isAndroid) {
        // the channel push messages also use (FCM android.notification.channel_id "updates")
        await _p.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.createNotificationChannel(
          const AndroidNotificationChannel('updates', 'Updates', description: 'Marks, fees, attendance, notices and other news from your schools', importance: Importance.high),
        );
      }
      final launch = await _p.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) _open(launch!.notificationResponse?.payload);
    } catch (e) {
      debugPrint('notifications unavailable: $e');
    }
  }

  static void _open(String? payload) {
    final school = payload?.split('|').first;
    if (school != null && school.length == 24) opened.value = school;
  }

  /// Asks for permission to notify, once per device.
  static Future<void> askOnce() async {
    if (!_ready || session.user.get('notify:asked') != null) return;
    session.user.put('notify:asked', '1');
    try {
      if (Platform.isAndroid) {
        await _p.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
      } else if (Platform.isIOS) {
        await _p.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(alert: true, badge: true, sound: true);
      } else if (Platform.isMacOS) {
        await _p.resolvePlatformSpecificImplementation<MacOSFlutterLocalNotificationsPlugin>()?.requestPermissions(alert: true, badge: true, sound: true);
      }
    } catch (_) {}
  }

  static Future<void> show(int id, String title, String body, String payload) async {
    if (!_ready) return;
    try {
      await _p.show(id: id, title: title, body: body, notificationDetails: details, payload: payload);
    } catch (_) {}
  }

  static final _timers = <String, Timer>{};

  /// Called after a school's live changes are stored: a moment later, notify what is new.
  static void changed(SchoolSync s) {
    if (!_ready) return;
    _timers[s.id]?.cancel();
    _timers[s.id] = Timer(const Duration(milliseconds: 1500), () => _notify(s));
  }

  static void _notify(SchoolSync s) {
    final me = s.ready?['user'] as String?;
    final cat = Catalogue.current;
    if (me == null || cat == null || s.downloading) return;
    final news = newUpdates(s, me, cat);
    if (news == null || news.isEmpty) return;
    // a phone that is open on the app already shows them under the bell
    final state = WidgetsBinding.instance.lifecycleState;
    final mobile = Platform.isAndroid || Platform.isIOS;
    if (mobile && state == AppLifecycleState.resumed) return;
    final school = (session.user.school(s.id)?['name'] as String?) ?? 'Your school';
    if (news.length <= 3) {
      for (final (i, n) in news.indexed) {
        unawaited(show((s.id.hashCode + n.$3 + i) & 0x7fffffff, n.$1, '$school · ${n.$2}', '${s.id}|'));
      }
    } else {
      unawaited(show(s.id.hashCode & 0x7fffffff, '${news.length} updates', '$school · ${news.take(3).map((n) => n.$1).join(', ')}…', '${s.id}|'));
    }
  }
}

/// Updates that arrived since the last call (title, meta, time), of the kinds the user keeps on.
/// The first call for a school only sets the mark, so a fresh download announces nothing.
@visibleForTesting
List<(String, String, int)>? newUpdates(SchoolSync s, String me, Catalogue cat) {
  final key = 'notified:${s.id}';
  final now = DateTime.now().millisecondsSinceEpoch;
  final mark = int.tryParse(s.store.get(key) ?? '');
  final a = Access.compute(s.db, me, cat, s.ready);
  final updates = computeToday(s.db, a).updates;
  if (mark == null) {
    s.store.put(key, '$now');
    return null;
  }
  final out = [
    for (final u in updates)
      if (u.when > mark && u.when <= now + 60000 && s.store.get('mute:${kindOf(u)}') == null) (u.title, u.meta, u.when),
  ];
  if (out.isNotEmpty) s.store.put(key, '${out.map((x) => x.$3).reduce((x, y) => x > y ? x : y)}');
  return out;
}
