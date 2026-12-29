// AI content mode in the Console: the setting (who sees the switch, what it asks, a refusal said plainly), the labels for
// content published without review with its Review and Undo buttons, and the offer to mark comments fixed.
import 'package:eduxal_staff/pages/ai_content.dart';
import 'package:eduxal_staff/pages/content_widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'stand_in.dart';

void main() {
  final s = StandIn();
  var mode = 'review';
  var connector = true;
  var audit = <Map<String, Object?>>[];

  setUpAll(s.start);
  setUp(() {
    s.log.clear();
    s.bodies.clear();
    mode = 'review';
    connector = true;
    audit = [
      {'id': 'a1', 'staff': 's1', 'name': 'Wanjiru Head', 'at': 1797638400000, 'from': 'review', 'to': 'direct'},
    ];
    s.handler = (m, u, b) {
      if (u.path == '/system/ai-content' && m == 'GET') {
        return {
          'mode': mode,
          'updated': 1797638400000,
          'by': {'id': 's1', 'name': 'Wanjiru Head'},
          'can_change': true,
          'connector': connector,
        };
      }
      if (u.path == '/system/ai-content' && m == 'PUT') {
        if (!connector && (b as Map)['mode'] == 'direct') return const Reply(409, {'error': 'connector_not_ready', 'message': 'no connector key'});
        mode = (b as Map)['mode'] as String;
        return {'mode': mode, 'changed': true};
      }
      if (u.path == '/system/ai-content/audit') return {'items': audit};
      return null;
    };
  });

  Future<void> page(WidgetTester t, {Size size = const Size(1000, 900)}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: AiContentPage())));
    await t.pumpAndSettle();
  }

  group('the setting', () {
    testWidgets('Review is the default; the switch and the audit show for those who may change it', (t) async {
      s.can({'platform': ['view', 'set AI content']});
      await page(t);
      expect(find.text('Review: needs approval'), findsOneWidget);
      expect(find.textContaining('Changed by Wanjiru Head'), findsOneWidget);
      expect(t.widget<ListTile>(find.byKey(const Key('aiMode:review'))).selected, isTrue);
      expect(t.widget<ListTile>(find.byKey(const Key('aiMode:direct'))).selected, isFalse);
      expect(find.textContaining('Wanjiru Head · Review to Direct'), findsOneWidget);
    });

    testWidgets('others see it read only: no switch, no audit, and no request for the audit', (t) async {
      s.can({'platform': ['view']});
      await page(t);
      expect(find.text('Review: needs approval'), findsOneWidget);
      expect(find.byKey(const Key('aiMode:direct')), findsNothing);
      expect(find.byKey(const Key('aiReadOnly')), findsOneWidget);
      expect(find.text('Changes'), findsNothing);
      expect(s.log.where((l) => l.contains('audit')), isEmpty);
    });

    testWidgets('switching to Direct says what will happen, and changes nothing until confirmed', (t) async {
      s.can({'platform': ['view', 'set AI content']});
      await page(t);
      await t.tap(find.byKey(const Key('aiMode:direct')));
      await t.pumpAndSettle();
      expect(find.text(directConfirm), findsOneWidget);
      expect(find.textContaining('published to schools at once, without review'), findsOneWidget);
      expect(find.textContaining('What is waiting in review stays waiting'), findsOneWidget);
      expect(s.log.where((l) => l.startsWith('PUT')), isEmpty);
      await t.tap(find.text('Direct').last);
      await t.pumpAndSettle();
      expect(s.bodies['PUT /system/ai-content'], {'mode': 'direct', 'confirm': true});
      expect(find.text('Direct: goes to production at once'), findsOneWidget);
      expect(t.widget<ListTile>(find.byKey(const Key('aiMode:direct'))).selected, isTrue);
    });

    testWidgets('switching back to Review confirms too', (t) async {
      mode = 'direct';
      s.can({'platform': ['view', 'set AI content']});
      await page(t);
      await t.tap(find.byKey(const Key('aiMode:review')));
      await t.pumpAndSettle();
      expect(find.text(reviewConfirm), findsOneWidget);
      expect(s.log.where((l) => l.startsWith('PUT')), isEmpty);
      await t.tap(find.text('Review').last);
      await t.pumpAndSettle();
      expect(s.bodies['PUT /system/ai-content'], {'mode': 'review', 'confirm': true});
      expect(find.text('Review: needs approval'), findsOneWidget);
    });

    testWidgets('no connector: the refusal is said plainly and the mode stays', (t) async {
      connector = false;
      s.can({'platform': ['view', 'set AI content']});
      await page(t);
      expect(find.text(connectorMissing), findsOneWidget, reason: 'the page already says it');
      await t.tap(find.byKey(const Key('aiMode:direct')));
      await t.pumpAndSettle();
      await t.tap(find.text('Direct').last);
      await t.pumpAndSettle();
      expect(find.text(connectorMissing), findsNWidgets(2), reason: 'and the form shows the refusal');
      expect(find.textContaining('connector_not_ready'), findsNothing);
      expect(mode, 'review');
    });

    testWidgets('on a phone it fits and still works', (t) async {
      s.can({'platform': ['view', 'set AI content']});
      await page(t, size: const Size(390, 844));
      expect(find.byKey(const Key('aiMode:direct')), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });

  group('published without review', () {
    final direct = {'version': 'v2', 'previous': 'v1', 'undone': 0, 'created': 1797638400000};

    Future<void> bar(WidgetTester t, {required bool canPublish, Map<String, Object?>? d}) async {
      t.view.physicalSize = const Size(900, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      s.handler = (m, u, b) => u.path.endsWith('/direct/undo') ? {'status': 0, 'content': null, 'version': 'v2'} : null;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DirectBar(kind: 'lessons', id: 'l1', direct: d ?? direct, canPublish: canPublish, onChanged: () async {}),
          ),
        ),
      );
      await t.pumpAndSettle();
    }

    testWidgets('labels and the two buttons, for people who may publish', (t) async {
      await bar(t, canPublish: true);
      expect(find.text('Written by AI'), findsOneWidget);
      expect(find.text('Published without review'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Review'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Undo'), findsOneWidget);
    });

    testWidgets('people who may not publish see the labels and no buttons', (t) async {
      await bar(t, canPublish: false);
      expect(find.text('Written by AI'), findsOneWidget);
      expect(find.text('Published without review'), findsOneWidget);
      expect(find.byKey(const Key('directReview')), findsNothing);
      expect(find.byKey(const Key('directUndo')), findsNothing);
    });

    testWidgets('Review asks, says what happens, then sends the version back to review', (t) async {
      await bar(t, canPublish: true);
      await t.tap(find.byKey(const Key('directReview')));
      await t.pumpAndSettle();
      expect(find.text('Send back to review?'), findsOneWidget);
      expect(find.textContaining('stops being live'), findsOneWidget);
      expect(find.textContaining('three approvals'), findsOneWidget);
      expect(s.log.where((l) => l.startsWith('POST')), isEmpty);
      await t.tap(find.text('Review').last);
      await t.pumpAndSettle();
      expect(s.bodies['POST /system/lessons/l1/direct/undo'], {'to': 'review'});
    });

    testWidgets('Undo returns to the earlier version and keeps this one as a draft', (t) async {
      await bar(t, canPublish: true);
      await t.tap(find.byKey(const Key('directUndo')));
      await t.pumpAndSettle();
      expect(find.text('Return to the earlier version?'), findsOneWidget);
      expect(find.textContaining('stays as a draft'), findsOneWidget);
      await t.tap(find.text('Undo').last);
      await t.pumpAndSettle();
      expect(s.bodies['POST /system/lessons/l1/direct/undo'], {'to': 'earlier'});
    });

    testWidgets('with nothing live before, the confirm says schools will have nothing', (t) async {
      await bar(t, canPublish: true, d: {...direct, 'previous': null});
      await t.tap(find.byKey(const Key('directUndo')));
      await t.pumpAndSettle();
      expect(find.textContaining('Nothing was live before it'), findsOneWidget);
    });

    testWidgets('the version list labels each AI version, and each one published without review', (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VersionList(
              items: [
                {'version': 'v3', 'source': 'ai', 'direct': true, 'current': true, 'author_name': null, 'created': 1, 'size': 10},
                {'version': 'v2', 'source': 'ai', 'direct': false, 'created': 1, 'size': 10},
                {'version': 'v1', 'source': 'human', 'direct': false, 'author_name': 'Amina', 'created': 1, 'size': 10},
              ],
              onOpen: (_) {},
            ),
          ),
        ),
      );
      expect(find.text('Written by AI'), findsNWidgets(2));
      expect(find.text('Published without review'), findsOneWidget);
    });
  });

  group('comments fixed offer', () {
    Future<void> open(WidgetTester t, int n) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(builder: (c) => TextButton(onPressed: () => offerFixed(c, kind: 'questions', id: 'q1', count: n), child: const Text('go'))),
          ),
        ),
      );
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
    }

    testWidgets('Fixed marks the accepted comments of the item fixed', (t) async {
      s.handler = (m, u, b) => {'fixed': 3};
      await open(t, 3);
      expect(find.text('Mark 3 comments fixed?'), findsOneWidget);
      await t.tap(find.text('Fixed'));
      await t.pumpAndSettle();
      expect(s.bodies['POST /system/comments/fix'], {'resource': 8, 'object': 'q1'});
    });

    testWidgets('Not now changes nothing', (t) async {
      await open(t, 1);
      expect(find.text('Mark 1 comment fixed?'), findsOneWidget);
      await t.tap(find.text('Not now'));
      await t.pumpAndSettle();
      expect(s.log.where((l) => l.startsWith('POST')), isEmpty);
    });

    testWidgets('no offer when no comment waits', (t) async {
      await open(t, 0);
      expect(find.textContaining('fixed?'), findsNothing);
    });

    testWidgets('the third approval answers comments: > 0 and the box offers it', (t) async {
      s.can({'reviews': ['approve', 'request changes', 'reject']});
      s.handler = (m, u, b) => u.path == '/system/reviews' ? {'status': 2, 'comments': 2} : null;
      var done = false;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReviewBox(kind: 'lessons', object: 'l1', version: 'v9', chain: const [], onDone: (_) => done = true),
          ),
        ),
      );
      await t.tap(find.text('Approve'));
      await t.pumpAndSettle();
      expect(find.text('Mark 2 comments fixed?'), findsOneWidget);
      expect(done, isFalse, reason: 'the page moves on after the answer');
      await t.tap(find.text('Not now'));
      await t.pumpAndSettle();
      expect(done, isTrue);
    });
  });
}
