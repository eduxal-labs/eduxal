// Store limits (guard 11): a line for the stock tables names the store kinds it covers in `path`.
import 'dart:convert';
import 'dart:io';

import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_core/eduxal_core.dart' show TokenStore;
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/data/user_store.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Catalogue cat;
  late TokenStore tokens;
  Access access(List<(String, String, String)> lines, {bool owner = false}) {
    final sync = SchoolSync.memory(hexOf(newId()), tokens, UserStore(Db.memory()));
    int r(String t) => cat.table(t)!.id;
    int a(String t, String x) => cat.table(t)!.action(x)!.id;
    return Access.compute(sync.db, hexOf(newId()), cat, {
      'owner': owner,
      'can': [for (final (t, x, kinds) in lines) Grant(r(t), a(t, x), Scope.school, null, kinds.isEmpty ? null : storeGuard, null, path: kinds.isEmpty ? null : kinds).toJson()],
    });
  }

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    tokens = await TokenStore.open('t');
    final raw = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
    cat = Catalogue.parse(raw);
    Schema.from(raw);
    SharedPreferences.setMockInitialValues({});
  });

  test('a cook (kitchen = 1) may act only in kitchen stores', () {
    final cook = access([('movements', 'out', '1'), ('counts', 'count', '1'), ('stock', 'list', '1')]);
    expect(cook.anywhere('movements', 'out'), isTrue, reason: 'somewhere at all: the button may show on a kitchen item');
    expect(cook.can('movements', 'out', const [], 1), isTrue);
    for (final other in [0, 2, 3, 4, 5]) {
      expect(cook.can('movements', 'out', const [], other), isFalse, reason: 'store kind $other');
      expect(cook.can('counts', 'count', const [], other), isFalse);
    }
    expect(cook.can('counts', 'count', const [], 1), isTrue);
    expect(cook.can('movements', 'out'), isFalse, reason: 'a row about no store is refused, as the school does');
    expect(cook.can('movements', 'receive', const [], 1), isFalse, reason: 'no such line');
  });

  test('a nurse (dispensary = 4) and a line naming two kinds', () {
    final nurse = access([('movements', 'receive', '4'), ('movements', 'out', '1,5')]);
    expect(nurse.can('movements', 'receive', const [], 4), isTrue);
    expect(nurse.can('movements', 'receive', const [], 1), isFalse);
    expect(nurse.can('movements', 'out', const [], 1), isTrue);
    expect(nurse.can('movements', 'out', const [], 5), isTrue);
    expect(nurse.can('movements', 'out', const [], 4), isFalse);
  });

  test('a line without a limit covers every store, and an owner too; a limit is not an "only where" condition', () {
    final keeper = access([('movements', 'out', '')]);
    for (final k in [0, 1, 2, 3, 4, 5]) {
      expect(keeper.can('movements', 'out', const [], k), isTrue);
    }
    expect(keeper.can('movements', 'out'), isTrue);
    expect(access(const [], owner: true).can('movements', 'out', const [], 3), isTrue);
    final cook = access([('movements', 'out', '1')]);
    expect(cook.grants.single.conditioned, isFalse);
    expect(cook.grants.single.storeKinds, {1});
    expect(cook.holdsFully(cat.table('movements')!.id, cat.table('movements')!.action('out')!.id), isFalse, reason: 'a limited line is not the whole school');
  });
}
