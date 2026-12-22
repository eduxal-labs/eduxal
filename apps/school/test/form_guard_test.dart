import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

void main() {
  testWidgets('a form with typed changes asks before closing; an untouched one closes at once', (t) async {
    t.view.physicalSize = const Size(1400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    bool? result;
    await t.pumpWidget(MaterialApp(
      home: Builder(
        builder: (c) => TextButton(
          onPressed: () async => result = await openForm(c, title: 'Edit name', fields: const [FieldSpec('name', 'Name')], submit: 'Save', onSubmit: (_) async {}),
          child: const Text('open'),
        ),
      ),
    ));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Close'));
    await t.pumpAndSettle();
    expect(find.text('Edit name'), findsNothing);
    expect(result, isFalse);

    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField).first, 'Amina');
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(find.text('Discard your changes?'), findsOneWidget);
    await t.tap(find.text('Keep editing'));
    await t.pumpAndSettle();
    expect(find.text('Edit name'), findsOneWidget);
    await t.tap(find.byTooltip('Close'));
    await t.pumpAndSettle();
    await t.tap(find.text('Discard'));
    await t.pumpAndSettle();
    expect(find.text('Edit name'), findsNothing);
  });
}
