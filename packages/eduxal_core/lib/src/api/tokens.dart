// Access and refresh tokens, kept across restarts in shared preferences.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Tokens {
  const Tokens({required this.access, required this.refresh, required this.expires});
  final String access;
  final String refresh;

  /// Unix ms when the access token expires.
  final int expires;

  factory Tokens.fromJson(Map<String, dynamic> j) =>
      Tokens(access: j['access'] as String, refresh: j['refresh'] as String, expires: (j['expires'] as num?)?.toInt() ?? 0);
  Map<String, dynamic> toJson() => {'access': access, 'refresh': refresh, 'expires': expires};

  /// The session id inside the access token (`sid`), so a refresh is not mistaken for a new sign-in.
  String get session {
    try {
      final part = access.split('.')[1];
      final norm = base64Url.normalize(part);
      final m = jsonDecode(utf8.decode(base64Url.decode(norm))) as Map;
      return (m['sid'] as String?) ?? access;
    } catch (_) {
      return access;
    }
  }
}

/// Holds the current tokens and tells listeners when they change (sign-in, refresh, sign-out).
class TokenStore extends ValueNotifier<Tokens?> {
  TokenStore._(this._prefs, this._key, Tokens? t) : super(t);
  final SharedPreferences _prefs;
  final String _key;

  static Future<TokenStore> open(String key) async {
    final prefs = await SharedPreferences.getInstance();
    Tokens? t;
    try {
      final s = prefs.getString(key);
      if (s != null) t = Tokens.fromJson(jsonDecode(s) as Map<String, dynamic>);
    } catch (_) {
      t = null;
    }
    return TokenStore._(prefs, key, t);
  }

  Future<void> set(Tokens? t) async {
    if (t == null) {
      await _prefs.remove(_key);
    } else {
      await _prefs.setString(_key, jsonEncode(t.toJson()));
    }
    value = t;
  }
}
