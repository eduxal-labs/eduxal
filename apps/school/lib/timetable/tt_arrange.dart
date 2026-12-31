// A person's own arrangement of a timetable on their device: the width of the time columns, of the names at the left and the height of the rows,
// kept for each view. Nothing is sent anywhere. Without it everything fits the window by itself.

import 'dart:convert';

import '../session.dart';
import 'tt_data.dart';

class TtArrange {
  const TtArrange({this.nameW, this.rowH, this.cols = const {}});

  /// The width of the names at the left, the height of a row (null: made to fit), and the width of single time columns by their times.
  final double? nameW;
  final double? rowH;
  final Map<String, double> cols;

  bool get isAuto => nameW == null && rowH == null && cols.isEmpty;

  static const auto = TtArrange();

  static String colKey(TtCol c) => '${c.starts}-${c.ends}';

  TtArrange with_({double? nameW, double? rowH, Map<String, double>? cols}) => TtArrange(nameW: nameW ?? this.nameW, rowH: rowH ?? this.rowH, cols: cols ?? this.cols);

  String encode() => jsonEncode({if (nameW != null) 'n': nameW, if (rowH != null) 'r': rowH, if (cols.isNotEmpty) 'c': cols});

  static TtArrange decode(String? text) {
    if (text == null || text.isEmpty) return auto;
    try {
      final m = jsonDecode(text) as Map<String, dynamic>;
      double? d(Object? v) => v is num && v > 0 && v.isFinite ? v.toDouble() : null;
      return TtArrange(
        nameW: d(m['n']),
        rowH: d(m['r']),
        cols: {
          for (final e in ((m['c'] as Map?) ?? const {}).entries)
            if (d(e.value) != null) e.key as String: d(e.value)!,
        },
      );
    } catch (_) {
      return auto;
    }
  }

  @override
  bool operator ==(Object other) => other is TtArrange && other.nameW == nameW && other.rowH == rowH && other.cols.length == cols.length && other.cols.entries.every((e) => cols[e.key] == e.value);
  @override
  int get hashCode => Object.hash(nameW, rowH, cols.length);
}

String _key(String school, String view) => 'tt:arrange:$school:$view';

/// What this person arranged for this view on this device.
TtArrange loadArrange(String school, String view) {
  try {
    return TtArrange.decode(session.user.get(_key(school, view)));
  } catch (_) {
    return TtArrange.auto;
  }
}

void saveArrange(String school, String view, TtArrange a) {
  try {
    session.user.put(_key(school, view), a.isAuto ? null : a.encode());
  } catch (_) {}
}
