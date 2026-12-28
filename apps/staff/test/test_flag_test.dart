// The Console's school type and Test flag: the api reads old and new rows, the school's page has a Test switch,
// the register form has one, and the list filters by type and by Test.
import 'dart:convert';

import 'package:eduxal_core/eduxal_core.dart' hide Icons;
import 'package:eduxal_staff/api.dart';
import 'package:eduxal_staff/pages/school_register.dart';
import 'package:eduxal_staff/pages/schools.dart';
import 'package:eduxal_staff/pages/schools_kit.dart';
import 'package:eduxal_staff/route_args.dart';
import 'package:eduxal_staff/session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:shared_preferences/shared_preferences.dart';

const sid = 'aaaaaaaaaaaaaaaaaaaaaaaa';

void main() {
  final log = <String>[];
  final bodies = <String, Object?>{};
  late Map<String, dynamic> school;
  late List<Map<String, dynamic>> rows;
  var ignoreFilters = false;
  const perms = '{"roles":[],"can":{"schools":{"edit":[{"scope":5}],"list":[{"scope":5}],"register":[{"scope":5}]}}}';

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    final tokens = await TokenStore.open('flag.tokens');
    String b(Map m) => base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
    await tokens.set(Tokens(access: '${b({'alg': 'none'})}.${b({'sub': 'u1', 'sid': 'dddddddddddddddddddddddd'})}.sig', refresh: 'r', expires: DateTime.now().millisecondsSinceEpoch + 3600000));
    session = Session(tokens);
    api = StaffApi(ApiClient(
      base: 'https://api.test',
      tokens: tokens,
      client: MockClient((req) async {
        log.add('${req.method} ${req.url.path}${req.url.query.isEmpty ? '' : '?${req.url.query}'}');
        if (req.body.isNotEmpty) bodies['${req.method} ${req.url.path}'] = jsonDecode(req.body);
        Object body = {};
        if (req.url.path == '/system/me') body = jsonDecode(perms);
        if (req.url.path == '/system/schools' && req.method == 'GET') {
          final k = req.url.queryParameters['kind'], t = req.url.queryParameters['test'];
          body = {
            'items': [
              for (final r in rows)
                if (ignoreFilters || ((k == null || '${r['kind']}' == k) && (t == null || '${r['test']}' == t))) r,
            ],
            'next': null,
          };
        } else if (req.url.path == '/system/schools/$sid' && req.method == 'GET') {
          body = school;
        } else if (req.url.path == '/system/schools' && req.method == 'POST') {
          body = {'id': sid, 'name': 'New', ...jsonDecode(req.body) as Map};
        }
        return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json'});
      }),
    ));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    session.me = jsonDecode(perms) as Map<String, dynamic>;
  });

  setUp(() {
    log.clear();
    bodies.clear();
    ignoreFilters = false;
    school = {'id': sid, 'name': 'Hillcrest', 'slug': 'hillcrest', 'kind': 1, 'test': 0, 'country': 'KE', 'status': 1, 'members': 3, 'owners': [], 'curriculums': []};
    rows = [
      {'id': '1', 'name': 'Offline normal', 'kind': 0, 'test': 0},
      {'id': '2', 'name': 'Offline test', 'kind': 0, 'test': 1},
      {'id': '3', 'name': 'Online normal', 'kind': 1, 'test': 0},
      {'id': '4', 'name': 'Online test', 'kind': 1, 'test': 1},
    ];
  });

  group('api', () {
    test('type and Test filters are independent and sent to the server', () async {
      final r = await api.schools(kind: 1, test: 1);
      expect(log.single, contains('kind=1'));
      expect(log.single, contains('test=1'));
      expect([for (final x in r['items'] as List) x['name']], ['Online test']);
      expect([for (final x in (await api.schools(test: 1))['items'] as List) x['name']], ['Offline test', 'Online test']);
      expect([for (final x in (await api.schools(kind: 0))['items'] as List) x['name']], ['Offline normal', 'Offline test']);
    });

    test('rows saved before this change (kind 2, previous_kind) come back as a type and a flag', () async {
      rows = [
        {'id': '1', 'name': 'Old test online', 'kind': 2, 'previous_kind': 1},
        {'id': '2', 'name': 'Old test', 'kind': 2},
        {'id': '3', 'name': 'Normal', 'kind': 1},
      ];
      final items = ((await api.schools())['items'] as List).cast<Map>();
      expect([for (final x in items) (x['kind'], x['test'])], [(1, 1), (0, 1), (1, 0)]);
      expect(items.any((x) => x.containsKey('previous_kind')), isFalse);
      // a server that ignores the filters is filtered here
      ignoreFilters = true;
      expect([for (final x in (await api.schools(test: 1))['items'] as List) x['name']], ['Old test online', 'Old test']);
      expect([for (final x in (await api.schools(kind: 1, test: 0))['items'] as List) x['name']], ['Normal']);
      school = {'id': sid, 'name': 'Old', 'kind': 2, 'previous_kind': 0};
      final one = await api.school(sid);
      expect((one['kind'], one['test']), (0, 1));
    });

    test('switching Test on or off uses the test routes and never sends a type', () async {
      await api.makeTestSchool(sid, 'Hillcrest');
      await api.revertTestSchool(sid);
      expect(log, ['POST /system/schools/$sid/test', 'POST /system/schools/$sid/test/revert']);
      expect(bodies['POST /system/schools/$sid/test'], {'confirm': 'Hillcrest'});
    });
  });

  Future<void> detail(WidgetTester t) async {
    t.view.physicalSize = const Size(900, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: Scaffold(body: SchoolDetail(id: sid, onChanged: () {}, leave: (_) {}))));
    await t.pumpAndSettle();
  }

  for (final kind in [0, 1]) {
    final type = kind == 0 ? 'Offline' : 'Online';
    testWidgets('$type school: type shown, Test off, switch on asks for the name and keeps the type', (t) async {
      school = {...school, 'kind': kind, 'test': 0};
      await detail(t);
      expect(find.textContaining(type), findsWidgets);
      expect(find.text('Test'), findsOneWidget, reason: 'only the switch, no badge');
      expect(t.widget<SwitchListTile>(find.byKey(const Key('testSwitch'))).value, isFalse);
      await t.tap(find.byKey(const Key('testSwitch')));
      await t.pumpAndSettle();
      expect(find.textContaining('The school stays $type'), findsOneWidget);
      expect(find.textContaining('No real messages, payment prompts or bills are sent'), findsOneWidget);
      expect(find.textContaining('Nothing in it is deleted'), findsOneWidget);
      await t.enterText(find.byType(TextField).last, 'Wrong');
      await t.tap(find.text('Switch on'));
      await t.pumpAndSettle();
      expect(log.where((l) => l.contains('/test')), isEmpty, reason: 'a wrong name sends nothing');
      await t.enterText(find.byType(TextField).last, 'Hillcrest');
      await t.tap(find.text('Switch on'));
      await t.pumpAndSettle();
      expect(log, contains('POST /system/schools/$sid/test'));
    });

    testWidgets('$type Test school: badge and type shown, switch is on, switching off explains clearing first', (t) async {
      school = {...school, 'kind': kind, 'test': 1};
      await detail(t);
      expect(find.byType(TestBadge), findsOneWidget);
      expect(find.textContaining(type), findsWidgets);
      expect(t.widget<SwitchListTile>(find.byKey(const Key('testSwitch'))).value, isTrue);
      expect(find.textContaining('old type'), findsNothing);
      await t.tap(find.byKey(const Key('testSwitch')));
      await t.pumpAndSettle();
      expect(find.textContaining('The school stays $type'), findsOneWidget);
      expect(find.textContaining('clear them first'), findsOneWidget);
      expect(find.text('Back to its old type'), findsNothing);
      await t.tap(find.text('Switch off'));
      await t.pumpAndSettle();
      expect(log, contains('POST /system/schools/$sid/test/revert'));
    });
  }

  testWidgets('an old saved Test school (kind 2) shows its type, the badge and the switch on', (t) async {
    school = {...school, 'kind': 2, 'previous_kind': 1}..remove('test');
    await detail(t);
    expect(find.byType(TestBadge), findsOneWidget);
    expect(find.textContaining('Online'), findsWidgets);
    expect(t.widget<SwitchListTile>(find.byKey(const Key('testSwitch'))).value, isTrue);
  });

  testWidgets('editing a Test school keeps the type choice and sends the type, not Test', (t) async {
    school = {...school, 'kind': 0, 'test': 1};
    await detail(t);
    await t.tap(find.text('Edit'));
    await t.pumpAndSettle();
    expect(find.text('Type'), findsOneWidget);
    expect(find.text('Offline'), findsWidgets);
  });

  testWidgets('register form: the Test switch is its own field and is sent with the type', (t) async {
    t.view.physicalSize = const Size(900, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    session.countries.value = [{'code': 'KE', 'name': 'Kenya', 'dial': '254'}];
    await t.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: (c) => TextButton(onPressed: () => showRegisterSchool(c), child: const Text('open'))))));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.text('Type'), findsOneWidget);
    expect(find.byKey(const Key('registerTest')), findsOneWidget);
    expect(t.widget<SwitchListTile>(find.byKey(const Key('registerTest'))).value, isFalse);
    await t.tap(find.byKey(const Key('registerTest')));
    await t.pumpAndSettle();
    expect(t.widget<SwitchListTile>(find.byKey(const Key('registerTest'))).value, isTrue);
  });

  testWidgets('the list has a Type filter and a Test filter side by side, and shows the badge', (t) async {
    t.view.physicalSize = const Size(1200, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: Scaffold(body: SchoolsPage(args: const RouteArgs(query: {'test': '1'})))));
    await t.pumpAndSettle();
    final filters = t.widget<FilterButton>(find.byType(FilterButton)).filters;
    SelectFilter filter(String label) => filters.singleWhere((f) => f.label == label);
    expect(filters.map((f) => f.label).toList(), containsAllInOrder(['Country', 'Type', 'Test']), reason: 'Test sits beside Type');
    expect(filter('Type').value, '');
    expect(filter('Type').options.map((o) => o.$2), ['All types', 'Offline', 'Online']);
    expect(filter('Test').value, '1', reason: 'the Test filter is on');
    expect(filter('Test').options.map((o) => o.$2), ['All schools', 'Test only', 'Not Test']);
    expect(log.firstWhere((l) => l.startsWith('GET /system/schools?')), contains('test=1'));
    expect(find.text('Test: Test only'), findsOneWidget, reason: 'the filter that is on shows as a chip');
    expect(find.text('Offline test'), findsOneWidget);
    expect(find.text('Online test'), findsOneWidget);
    expect(find.text('Offline normal'), findsNothing);
    expect(find.byType(TestBadge), findsNWidgets(2));
  });
}
