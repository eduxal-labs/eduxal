import 'package:eduxal_core/eduxal_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('names are single words', () {
    expect([for (final k in [0, 1, 2]) schoolKindName(k)], ['Offline', 'Online', 'Test']);
    expect(schoolKindName(9), 'Other');
    expect(schoolKindName(null), 'Other');
  });

  test('a Test school has both sets of features', () {
    expect(hasOnline(kindTest) && hasOffline(kindTest), isTrue);
    expect(hasOnline(kindOffline), isFalse);
    expect(hasOffline(kindOnline), isFalse);
    expect(isTest(kindTest), isTrue);
    expect(isTest(kindOnline), isFalse);
  });

  test('Test is not offered when a school is registered or edited', () {
    expect(schoolKindChoices.map((c) => c.$2), ['Offline', 'Online']);
  });

  testWidgets('the Test badge says Test', (t) async {
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: TestBadge())));
    expect(find.text('Test'), findsOneWidget);
  });
}
