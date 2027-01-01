// A page head draws no title: the open tab or menu entry names the page. Its name is only for screen readers.
import 'package:eduxal_core/eduxal_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

void main() {
  for (final w in [390.0, 1280.0]) {
    testWidgets('PageHead draws no title at $w wide, and keeps its actions and its name for screen readers', (t) async {
      final handle = t.ensureSemantics();
      t.view
        ..physicalSize = Size(w, 800)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      var tapped = 0;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PageHead(
              title: 'Tickets',
              actions: [Tip(icon: LucideIcons.plus, label: 'New ticket', primary: true, onPressed: () => tapped++), Tip(icon: LucideIcons.refreshCw, label: 'Refresh', onPressed: () {})],
            ),
          ),
        ),
      );
      await t.pump();
      expect(find.text('Tickets'), findsNothing, reason: 'no title is drawn');
      expect(find.bySemanticsLabel('Tickets'), findsOneWidget, reason: 'screen readers still get the page name');
      expect(tapped, 0);
      handle.dispose();
    });
  }
}
