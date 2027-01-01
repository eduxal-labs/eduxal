import 'package:eduxal_core/eduxal_core.dart' show ExSwitch;
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' show TokenStore;
import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/data/user_store.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/screens/fin_settings.dart' show RulesTab;
import 'package:eduxal_school/screens/finance_settings.dart';
import 'package:eduxal_school/settings/school_part.dart' show SchoolPart;
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/ui/kit.dart' show schoolTheme;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Uint8List raw(int n) => Uint8List.fromList([for (var i = 0; i < 12; i++) i == 11 ? n : 0]);
  String id(int n) => hexOf(raw(n));
  late SchoolCtx ctx;
  const phone = Size(390, 844), desktop = Size(1280, 800);

  Future<void> show(WidgetTester t, Size size, {required bool owner, Widget page = const RulesTab()}) async {
    SharedPreferences.setMockInitialValues({});
    final j = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
    final cat = Catalogue.parse(j);
    Schema.from(j);
    final tokens = await TokenStore.open('t');
    final sync = SchoolSync.memory(id(900), tokens, UserStore(Db.memory()));
    ctx = SchoolCtx(id: id(900), name: 'Test School', sync: sync, access: Access.compute(sync.db, id(1), cat, {'owner': owner, 'can': []}), currency: 'KES', openSection: (_) {});
    t.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(theme: schoolTheme(), home: Scaffold(body: School(ctx: ctx, child: SingleChildScrollView(child: page)))));
    await t.pump();
  }

  const label = 'One person may do every step';

  testWidgets('the payments page has the M-Pesa row and the currency, and no time zone (that is under School)', (t) async {
    for (final size in [phone, desktop]) {
      await show(t, size, owner: true, page: const FinanceSettingsTab());
      expect(find.text('Currency'), findsOneWidget);
      expect(find.text('Time zone'), findsNothing);
      expect(find.text(label), findsNothing, reason: 'the switch is with the rules');
    }
  });

  testWidgets('an owner sees the switch, confirms before switching on, and the row shows at once', (t) async {
    for (final size in [phone, desktop]) {
      await show(t, size, owner: true);
      expect(find.text(label), findsOneWidget);
      expect(find.textContaining('Normally the person who asks'), findsOneWidget);
      await t.tap(find.byType(ExSwitch).first);
      await t.pumpAndSettle();
      expect(find.text('Let one person do every step?'), findsOneWidget, reason: 'asks first');
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(financeSettings(ctx.db).relaxed, isFalse);
      await t.tap(find.byType(ExSwitch).first);
      await t.pumpAndSettle();
      await t.tap(find.text('Switch on'));
      await t.pumpAndSettle();
      expect(financeSettings(ctx.db).relaxed, isTrue, reason: 'optimistic');
      final queued = ctx.db.select('SELECT "values" FROM changes WHERE status = 0');
      expect(queued.length, 1);
      expect(((jsonDecode(queued.single['values'] as String) as Map)['undo'] as List).length, 1, reason: 'a refusal can put it back');
    }
  });

  testWidgets('the time zone sheet opens on "from the country", and saving it unchanged sends nothing', (t) async {
    await show(t, phone, owner: true, page: const SizedBox(height: 700, child: SchoolPart()));
    await t.tap(find.text('Time zone'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('Common zones'), findsWidgets);
    await t.ensureVisible(find.text('Save'));
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(ctx.db.count('SELECT count(*) FROM changes'), 0);
  });

  testWidgets('a person who is not an owner gets no switch', (t) async {
    for (final size in [phone, desktop]) {
      await show(t, size, owner: false);
      expect(find.text(label), findsNothing);
    }
  });

  testWidgets('changing one setting keeps the others', (t) async {
    await show(t, phone, owner: true);
    final s = ctx.sync;
    final row = {'id': bytesOf(ctx.id)};
    s.act('settings', 'currency', SettingsCurrency(currency: 'UGX'), what: 'c', local: (l) => l.put('settings', {...row, 'days': 31, 'currency': 'UGX'}));
    s.act('settings', 'zone', SettingsZone(zone: 'Africa/Kampala'), what: 'z', local: (l) => l.put('settings', {...row, 'days': 31, 'zone': 'Africa/Kampala'}));
    s.act('settings', 'relax', SettingsRelax(relaxed: true), what: 'r', local: (l) => l.put('settings', {...row, 'days': 31, 'relaxed': 1}));
    s.act('settings', 'zone', SettingsZone(), what: 'z0', local: (l) => l.put('settings', {...row, 'days': 31, 'zone': null}));
    await t.pump();
    final v = financeSettings(ctx.db);
    expect((v.currency, v.relaxed, v.zone), ('UGX', true, null));
    expect(ctx.db.value('SELECT days FROM settings'), 31);
  });


  test('refusals of the two-person rule point an owner to the switch', () {
    expect(relaxHintWords.hasMatch('you cannot approve your own request'), isTrue);
    expect(relaxHintWords.hasMatch('the person who approved cannot also release the funds'), isTrue);
    expect(relaxHintWords.hasMatch('you are paid in this run; someone else must pay it'), isTrue);
    expect(relaxHintWords.hasMatch('someone else must approve the run you made'), isTrue);
    expect(relaxHintWords.hasMatch('the register for that day was taken'), isFalse);
    expect(relaxHintWords.hasMatch('someone else must approve a charge you reported'), isFalse, reason: 'the switch does not change this rule');
    expect(relaxHintCodes, containsAll(['own_request', 'approver_releases', 'own_salary', 'own_run', 'approver_pays']));
    expect(relaxHint, allOf(contains('Settings'), contains('Finance')), reason: 'the switch is in Settings, Finance');
  });
}
