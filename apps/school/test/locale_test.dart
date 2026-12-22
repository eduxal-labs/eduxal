// The app starts and formats dates on phones set to any language (Console once stopped on the
// splash screen when the phone was not set to US English). The customer app formats dates without
// device-locale setup, so nothing at start-up depends on locale data being loaded.
// ignore_for_file: depend_on_referenced_packages
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:eduxal_school/api.dart';
import 'package:eduxal_school/ui/kit.dart';
import 'package:eduxal_school/ui/sign_in.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    final tokens = await TokenStore.open('t');
    api = SchoolApi(ApiClient(base: 'http://x', tokens: tokens, client: MockClient((_) async => http.Response('{"items":[]}', 200))));
  });
  for (final loc in const [Locale('en', 'GB'), Locale('en', 'KE'), Locale('sw', 'KE'), Locale('so', 'SO'), Locale('ar', 'SA'), Locale('fr')]) {
    testWidgets('starts and formats dates with the phone set to ${loc.toLanguageTag()}', (t) async {
      t.platformDispatcher.localesTestValue = [loc];
      t.platformDispatcher.localeTestValue = loc;
      addTearDown(t.platformDispatcher.clearAllTestValues);

      final ms = DateTime(2026, 12, 20, 9, 5).millisecondsSinceEpoch;
      expect(date(ms), isNotEmpty);
      expect(ago(ms), isNotEmpty);
      expect(money(690000, 'KES'), 'KES 6,900.00');

      await t.pumpWidget(MaterialApp(theme: schoolTheme(), home: const SignInPage()));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text('Welcome to Eduxal'), findsOneWidget);
    });
  }
}
