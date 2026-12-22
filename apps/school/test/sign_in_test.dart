// The phone step of sign-in: the Send code button sits right under the number (Geek, Dec 20: no
// big empty gap, no offline notice).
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
  testWidgets('send code button follows the phone field on a phone screen', (t) async {
    SharedPreferences.setMockInitialValues({});
    final tokens = await TokenStore.open('t');
    api = SchoolApi(ApiClient(base: 'http://x', tokens: tokens, client: MockClient((_) async => http.Response('{"items":[]}', 200))));
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(theme: schoolTheme(), home: const SignInPage()));
    await t.pumpAndSettle();

    expect(find.textContaining('works without internet'), findsNothing);
    final field = t.getRect(find.byType(TextField));
    final button = t.getRect(find.widgetWithText(FilledButton, 'Send code'));
    expect(button.top - field.bottom, lessThan(110), reason: 'button is right under the number');
    expect(button.bottom, lessThan(680), reason: 'no empty space pushing it to the bottom');
  });
}
