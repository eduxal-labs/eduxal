// Small readers for decoded JSON maps, so pages can use API answers without a model class per shape.

import 'client.dart';

extension JsonRead on Json {
  /// String or null.
  String? s(String k) {
    final v = this[k];
    return v == null ? null : '$v';
  }

  /// String, or '' when missing.
  String str(String k) => s(k) ?? '';

  /// int or null.
  int? n(String k) {
    final v = this[k];
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v);
    if (v is bool) return v ? 1 : 0;
    return null;
  }

  /// int, or 0 when missing.
  int i(String k) => n(k) ?? 0;

  double? d(String k) {
    final v = this[k];
    return v is num ? v.toDouble() : (v is String ? double.tryParse(v) : null);
  }

  bool b(String k) {
    final v = this[k];
    return v == true || (v is num && v != 0);
  }

  Json? obj(String k) {
    final v = this[k];
    return v is Map ? v.cast<String, dynamic>() : null;
  }

  List<Json> list(String k) => listOf(this[k]);

  List<String> strings(String k) {
    final v = this[k];
    return v is List ? v.map((e) => '$e').toList() : <String>[];
  }
}
