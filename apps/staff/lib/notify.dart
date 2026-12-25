// Asks once for permission to show notifications (Android 13+ and iOS), right after sign-in,
// so alerts such as new tickets or reviews can reach staff. Desktop and web need no prompt.

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> askNotifications() async {
  if (kIsWeb || !(defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS)) return;
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool('eduxal.staff.asked_notifications') ?? false) return;
  await prefs.setBool('eduxal.staff.asked_notifications', true);
  try {
    if (await Permission.notification.isDenied) await Permission.notification.request();
  } catch (_) {
    // No permission plugin on this platform: nothing to ask.
  }
}
