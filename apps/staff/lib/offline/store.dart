// The Console's saved answers on this device: one SQLite file per signed-in user and server, deleted at sign-out,
// when the session ends, and whenever another account signs in. It holds no tokens. (Web keeps answers in memory only.)
import 'dart:convert';

export 'store_stub.dart' if (dart.library.io) 'store_io.dart';

/// The user id inside an access token (`sub`), or null.
String? userOfToken(String? access) {
  if (access == null) return null;
  try {
    final part = access.split('.')[1];
    final m = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(part)))) as Map;
    return m['sub'] as String?;
  } catch (_) {
    return null;
  }
}
