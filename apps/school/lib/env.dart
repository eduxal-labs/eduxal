import 'dart:io' show Platform;

// Where the app talks to. Change at build time:
//   --dart-define=API=https://...   System API (sign-in, account, memberships)
//   --dart-define=SYNC=wss://...    School Durable Objects (sync)
//   --dart-define=DEMO=true         fill a sample school on this device, no server needed

const apiBase = String.fromEnvironment('API', defaultValue: 'https://api.eduxal.com');
const syncBase = String.fromEnvironment('SYNC', defaultValue: 'wss://api.eduxal.com');
const demoMode = bool.fromEnvironment('DEMO');

/// Development: open a school, section and screen at start, e.g. --dart-define=START=sunrise/classes
/// or sunrise/today/register (demo schools: sunrise, hillside, and blank: a new school with only its
/// owner). A demo build also reads EDUXAL_START from the environment, so one build opens any screen. Screens are listed in screens/routes.dart.
final startAt = const String.fromEnvironment('START').isNotEmpty || !demoMode ? const String.fromEnvironment('START') : (Platform.environment['EDUXAL_START'] ?? '');

/// Push (Firebase Cloud Messaging, Android and iOS). Off unless the build sets these, from the
/// Firebase project's app settings (not secrets: they ship inside every app):
///   --dart-define=FCM_PROJECT=... FCM_SENDER=... FCM_API_KEY=... FCM_APP_ANDROID=1:...:android:...
///   FCM_APP_IOS=1:...:ios:...
const fcmProject = String.fromEnvironment('FCM_PROJECT');
const fcmSender = String.fromEnvironment('FCM_SENDER');
const fcmApiKey = String.fromEnvironment('FCM_API_KEY');
const fcmAppAndroid = String.fromEnvironment('FCM_APP_ANDROID');
const fcmAppIos = String.fromEnvironment('FCM_APP_IOS');
