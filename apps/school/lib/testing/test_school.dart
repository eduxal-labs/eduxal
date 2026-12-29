// Test schools: the words and numbers the Accuracy pages use. Plain Dart, so it can be tested without a screen.
// The school decides everything (only a Test school, only owners).

typedef Json = Map<String, dynamic>;

/// How the pages reach the school: (method, path after /test/, body) -> the answer.
typedef TestCall = Future<Json> Function(String method, String path, [Json? body]);

/// "3 left today", "none left today".
String runsLeftWords(Json limit) {
  final left = (limit['left'] as num?)?.toInt() ?? 0, of = (limit['limit'] as num?)?.toInt() ?? 0;
  return left == 0 ? 'No marking runs left today' : '$left of $of marking runs left today';
}

/// A percent for the Accuracy page: 0.75 -> "75%".
String percent(num v) => '${(v * 100).round()}%';

/// "too strict" or "too generous" for an average difference (given minus expected).
String leaning(num difference) => difference < -0.005 ? 'too strict' : difference > 0.005 ? 'too generous' : 'about right';

/// A person made up by Generate: the server only ever gives them numbers starting with +999.
bool isMadeUp(String? phone) => phone != null && RegExp(r'^\+999\d{8}$').hasMatch(phone);

const unreviewedLabel = 'Not reviewed';
const tuningNote = 'These settings change what marking is asked and how sure it must be. They do not train the model.';
