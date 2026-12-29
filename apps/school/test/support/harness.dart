// Shared by the Generate and Needs-you tests: a school in memory (owner or not, Test or not, online or not) and a page around it.
import 'dart:convert';
import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart' show toastHost, TokenStore;
import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/data/user_store.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, Scaffold;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const meHex = '0a0a0a0a0a0a0a0a0a0a0a0a';
const schoolHex = 'aaaaaaaaaaaaaaaaaaaaaaaa';

late Map<String, dynamic> catalogueRaw;

Future<SchoolCtx> memorySchool({bool owner = true, bool test = true, bool online = true, bool onlineKind = false, void Function(String key)? openSection}) async {
  SharedPreferences.setMockInitialValues({});
  catalogueRaw = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
  Schema.current = Schema.from(catalogueRaw);
  final cat = Catalogue.parse(catalogueRaw);
  final tokens = await TokenStore.open('harness${owner ? 'o' : 'p'}$test');
  final sync = SchoolSync.memory(schoolHex, tokens, UserStore(Db.memory()));
  final access = Access.compute(sync.db, meHex, cat, {'owner': owner, 'can': const []}, onlineKind, !onlineKind, test);
  sync.onlineNow.value = online;
  return SchoolCtx(id: schoolHex, name: 'Test', sync: sync, access: access, currency: 'KES', openSection: openSection ?? (_) {});
}

/// A page inside the school, with toasts, at a size and text scale.
Future<void> pumpPage(WidgetTester t, SchoolCtx s, Widget page, {Size size = const Size(390, 844), double text = 1, bool still = false, Widget Function(Widget)? around}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final app = School(
    ctx: s,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text), disableAnimations: still), child: toastHost(c, w)),
      home: Scaffold(body: page),
    ),
  );
  await t.pumpWidget(around == null ? app : around(app));
  await t.pumpAndSettle();
}
