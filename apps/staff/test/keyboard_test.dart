// Sheets with typing rise above the on-screen keyboard (Geek, Dec 20: an email sheet was hidden behind it).
import 'package:eduxal_core/eduxal_core.dart';
import 'package:eduxal_staff/pages/staff_shared.dart';
import 'package:eduxal_staff/phone_field.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

void main() {
  const keyboard = 320.0;

  Future<BuildContext> phone(WidgetTester t) async {
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    late BuildContext ctx;
    await t.pumpWidget(
      MaterialApp(
        theme: eduxalTheme(),
        home: Scaffold(
          body: Builder(
            builder: (c) {
              ctx = c;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    return ctx;
  }

  Future<void> keyboardUp(WidgetTester t) async {
    t.view.viewInsets = const FakeViewPadding(bottom: keyboard * 3);
    await t.pumpAndSettle();
  }

  testWidgets('openForm sits above the keyboard', (t) async {
    final ctx = await phone(t);
    openForm(ctx, title: 'Edit', fields: const [FieldSpec('name', 'Name')], submit: 'Save', onSubmit: (_) async {});
    await t.pumpAndSettle();
    await keyboardUp(t);
    expect(t.getRect(find.byType(TextField)).bottom, lessThanOrEqualTo(844 - keyboard));
    expect(t.getRect(find.text('Save')).bottom, lessThanOrEqualTo(844 - keyboard));
  });

  testWidgets('showSheet sits above the keyboard', (t) async {
    final ctx = await phone(t);
    showSheet<void>(ctx, (c) => const Column(mainAxisSize: MainAxisSize.min, children: [TextField(), Text('Save')]));
    await t.pumpAndSettle();
    await keyboardUp(t);
    expect(t.getRect(find.byType(TextField)).bottom, lessThanOrEqualTo(844 - keyboard));
    expect(t.getRect(find.text('Save')).bottom, lessThanOrEqualTo(844 - keyboard));
  });

  testWidgets('openModalSheet keeps its field above the keyboard', (t) async {
    final ctx = await phone(t);
    openModalSheet<void>(ctx, title: 'Sheet', builder: (c) => ListView(children: const [SizedBox(height: 300), TextField(autofocus: true)]));
    await t.pumpAndSettle();
    await keyboardUp(t);
    expect(t.takeException(), isNull);
    expect(t.getRect(find.byType(TextField)).bottom, lessThanOrEqualTo(844 - keyboard));
  });

  testWidgets('the country search sheet stays above the keyboard', (t) async {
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
  });

  testWidgets('KeyboardSheet stays above the keyboard', (t) async {
    final ctx = await phone(t);
    showModalBottomSheet<void>(
      context: ctx,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (c) => const KeyboardSheet(child: Column(children: [TextField(), Expanded(child: SizedBox()), Text('End')])),
    );
    await t.pumpAndSettle();
    await keyboardUp(t);
    expect(t.takeException(), isNull);
    expect(t.getRect(find.text('End')).bottom, lessThanOrEqualTo(844 - keyboard));
  });
}
