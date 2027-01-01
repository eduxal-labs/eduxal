// The scale editor of a curriculum: each grade is shown in its colour (chosen, or worked out from its place), a colour is chosen with the grid of
// swatches, and "suggested colours" gives the whole scale good ones.
import 'dart:convert';

import 'package:eduxal_core/eduxal_core.dart' hide Icons;
import 'package:eduxal_staff/api.dart';
import 'package:eduxal_staff/pages/curriculum_exams.dart';
import 'package:eduxal_staff/session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:shared_preferences/shared_preferences.dart';

const cid = 'bbbbbbbbbbbbbbbbbbbbbbbb';

void main() {
  final calls = <String>[];
  final bodies = <String, Object?>{};
  late List<Map<String, Object?>> items;
  const perms = '{"roles":[],"can":{"bands":{"view":[{"scope":5}],"add":[{"scope":5}],"edit":[{"scope":5}],"delete":[{"scope":5}]}}}';

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    final tokens = await TokenStore.open('colours.tokens');
    String b(Map m) => base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
    await tokens.set(Tokens(access: '${b({'alg': 'none'})}.${b({'sub': 'u1', 'sid': 'dddddddddddddddddddddddd'})}.sig', refresh: 'r', expires: DateTime.now().millisecondsSinceEpoch + 3600000));
    session = Session(tokens);
    api = StaffApi(ApiClient(
      base: 'https://api.test',
      tokens: tokens,
      client: MockClient((req) async {
        calls.add('${req.method} ${req.url.path}');
        if (req.body.isNotEmpty) bodies['${req.method} ${req.url.path}'] = jsonDecode(req.body);
        Object body = {};
        if (req.url.path == '/system/me') body = jsonDecode(perms);
        if (req.url.path == '/system/curriculums/$cid/bands') body = {'items': items};
        return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json'});
      }),
    ));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    session.me = jsonDecode(perms) as Map<String, dynamic>;
  });

  setUp(() {
    calls.clear();
    bodies.clear();
    items = [
      {'id': 'a1', 'label': 'A', 'min': 7500, 'max': 10000, 'points': 4, 'position': 0, 'colour': 40},
      {'id': 'a2', 'label': 'B', 'min': 5000, 'max': 7499, 'points': 3, 'position': 1, 'colour': null},
      {'id': 'a3', 'label': 'C', 'min': 0, 'max': 4999, 'points': 1, 'position': 2},
    ];
  });

  Future<void> open(WidgetTester t, Size size) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: GradingScale(level: 'curriculums', id: cid, chain: const []))),
    ));
    await t.pumpAndSettle();
  }

  Color fillOf(WidgetTester t, String label) => ((t.widget<Container>(find.ancestor(of: find.text(label), matching: find.byType(Container)).first)).decoration as BoxDecoration).color!;

  for (final size in [const Size(390, 800), const Size(1280, 800)]) {
    testWidgets('each grade shows in its colour: the chosen one, or the one its place suggests (${size.width.toInt()} wide)', (t) async {
      await open(t, size);
      final guess = suggestedGradeColours(['A', 'B', 'C']);
      expect(fillOf(t, 'A'), swatch(40), reason: 'the chosen colour');
      expect(fillOf(t, 'B'), swatch(guess[1]));
      expect(fillOf(t, 'C'), swatch(guess[2]));
      expect(find.text('Colour from its place in the scale'), findsNWidgets(2), reason: 'told which are not chosen');
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('suggested colours give the whole scale a colour from its place, keeping the grades and their limits', (t) async {
    await open(t, const Size(390, 800));
    await t.tap(find.byTooltip('Colours'));
    await t.pumpAndSettle();
    expect(find.text('Suggested colours?'), findsOneWidget);
    await t.tap(find.text('Use them'));
    await t.pumpAndSettle();
    final put = bodies['PUT /system/curriculums/$cid/bands'] as Map;
    final sent = (put['items'] as List).cast<Map>();
    expect([for (final x in sent) x['label']], ['A', 'B', 'C']);
    expect([for (final x in sent) x['colour']], suggestedGradeColours(['A', 'B', 'C']));
    expect([for (final x in sent) (x['min'], x['max'], x['points'])], [(7500, 10000, 4), (5000, 7499, 3), (0, 4999, 1)]);
  });

  testWidgets('a colour is chosen from the grid when a grade is edited, and can be cleared', (t) async {
    await open(t, const Size(1280, 800));
    await t.tap(find.textContaining('3 points'));
    await t.pumpAndSettle();
    expect(find.text('Edit B'), findsOneWidget);
    expect(find.byType(SwatchGrid), findsOneWidget);
    await t.ensureVisible(find.bySemanticsLabel('Colour 22'));
    await t.tap(find.bySemanticsLabel('Colour 22'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Save'));
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect((bodies['PATCH /system/bands/a2'] as Map)['colour'], 21);
    // the one that has a colour: clear it, and only then does the server hear null
    await t.tap(find.textContaining('4 points'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('No colour'));
    await t.tap(find.text('No colour'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Save'));
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    final patch = bodies['PATCH /system/bands/a1'] as Map;
    expect(patch.containsKey('colour'), isTrue);
    expect(patch['colour'], isNull);
  });
}
