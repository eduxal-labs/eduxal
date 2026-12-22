// Sheets with typing rise above the on-screen keyboard (Geek, Dec 20: the email sheet was hidden
// behind the keyboard).
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:eduxal_school/ui/kit.dart';
import 'package:eduxal_school/ui/sign_in.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

void main() {
  const keyboard = 320.0;

  Future<BuildContext> phone(WidgetTester t) async {
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    late BuildContext ctx;
    await t.pumpWidget(MaterialApp(theme: schoolTheme(), home: Scaffold(body: Builder(builder: (c) {
      ctx = c;
      return const SizedBox.expand();
    }))));
    return ctx;
  }

  Future<void> keyboardUp(WidgetTester t) async {
    t.view.viewInsets = const FakeViewPadding(bottom: keyboard * 3);
    await t.pumpAndSettle();
  }

  testWidgets('a form sheet (e.g. your email) sits above the keyboard', (t) async {
    final ctx = await phone(t);
    openForm(ctx, title: 'Your email', fields: const [FieldSpec('email', 'Email', type: FieldType.email)], submit: 'Save', onSubmit: (_) async {});
    await t.pumpAndSettle();
    await keyboardUp(t);
    final field = t.getRect(find.byType(TextField));
    final save = t.getRect(find.text('Save'));
    expect(field.bottom, lessThanOrEqualTo(844 - keyboard));
    expect(save.bottom, lessThanOrEqualTo(844 - keyboard));
  });

  testWidgets('a sheet opened with openSheet sits above the keyboard', (t) async {
    final ctx = await phone(t);
    openSheet<void>(ctx, title: 'Note', builder: (_) => const TextField(), action: 'Save');
    await t.pumpAndSettle();
    await keyboardUp(t);
    expect(t.getRect(find.byType(TextField)).bottom, lessThanOrEqualTo(844 - keyboard));
    expect(t.getRect(find.text('Save')).bottom, lessThanOrEqualTo(844 - keyboard));
  });

  testWidgets('the country search list stays above the keyboard', (t) async {
    final ctx = await phone(t);
    showModalBottomSheet<String>(
      context: ctx,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (c) => CountrySheet(countries: [for (var i = 0; i < 40; i++) {'code': 'KE', 'name': 'Country $i', 'prefix': '+254'}], value: 'KE'),
    );
    await t.pumpAndSettle();
    await keyboardUp(t);
    expect(t.takeException(), isNull);
    expect(t.getRect(find.byType(TextField)).bottom, lessThanOrEqualTo(844 - keyboard));
    final lastVisible = find.byType(ListTile).evaluate().map((e) => t.getRect(find.byWidget(e.widget)).top).reduce((a, b) => a > b ? a : b);
    expect(lastVisible, lessThan(844 - keyboard));
  });
}
