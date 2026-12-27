import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart';

/// Web: nothing is written to disk; answers live in memory until the page closes.
class ConsoleStore {
  static Future<void> bind(ReadCache cache, {required String server, String? user}) async {
    if (user != _user) cache.wipe();
    _user = user;
  }

  static String? _user;

  /// Sign-out and a session that ended: nothing may stay.
  static Future<void> wipe(ReadCache cache, {required String server}) async {
    _user = null;
    cache.wipe();
  }

  static void release() {}
  static int? get seq => null;
  static void setSeq(int n) {}
  static Future<void> setSaveLessons(ReadCache cache, bool on) async {
    cache.saveContent = on;
    if (!on) cache.clearContent();
  }

  static bool get persistent => false;
}
Future<Directory> Function() storeRoot = () async => throw UnsupportedError('no files on the web');
