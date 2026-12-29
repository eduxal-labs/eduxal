// Generate on each page against a real school engine on localhost, through the app's own code (MakeService, the contract's calls,
// the sync): grades and streams, students with 30 percent Islamic names and 60 percent girls (counts exact), invoices refused without a
// fee structure, then terms, structures, invoices and payments, undo (and the refusal when something depends on it), and clear.
// Not part of `flutter test`: see test_e2e/README.md.
//   flutter test --dart-define=SYNC=ws://localhost:8790 --dart-define=API=http://localhost:8790 test_e2e/make_e2e_test.dart

import 'dart:convert';
import 'dart:io';

import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/testing/make.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sync_e2e_test.dart' show adminPhone, signIn, until;
import 'test_flag_e2e_test.dart' as flag;

void main() {
  setUpAll(() async {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    final j = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
    Catalogue.parse(j);
    Schema.from(j);
    flag.adminToken = (await signIn(adminPhone, 'Admin Person'))['access'] as String;
  });

  test('each page’s maker: grades and streams, students (counts exact), needs, structures, invoices, payments, undo, clear', () async {
    final m = await flag.makeSchool(0);
    await flag.setTest(m, true);
    await flag.waitFlag(m, kind: 0, test: 1);
    final svc = MakeService(m.id, (method, path, [body]) => flag.api.testCall(m.id, method, path, body), pause: const Duration(milliseconds: 200));
    int n(String table, [String where = '1', List<Object?> args = const []]) => flag.n(m, table, where, args);
    Future<void> arrive(String table, int count) => until(() => n(table) == count, what: '$count $table reach the app', seconds: 60);

    await svc.ensure();
    expect(svc.unsupported, isFalse);
    for (final k in ['grades', 'streams', 'students', 'structures', 'invoices', 'payments', 'terms']) {
      expect(svc.offers(k), isTrue, reason: k);
    }

    Future<Maker> maker(String kind) async => (await svc.makers({})).firstWhere((x) => x.kind == kind);
    Future<MakeRun> make(String kind, Map<String, dynamic> options, {Map<String, String> context = const {}}) async {
      final mk = Make(kind, context: context);
      final p = await svc.preview(mk, options);
      expect(p.ready, isTrue, reason: '$kind: ${p.needs.map((x) => x.message)}');
      final r = await svc.run(mk, options, summary: '${p.total} $kind');
      expect(r.error, isNull, reason: '$kind');
      expect(r.done, isTrue);
      return r;
    }

    // streams need classes' grades first: the school says so, and says which maker
    final streams0 = await maker('streams');
    expect(streams0.ready, isFalse);
    expect(streams0.needs.map((x) => x.code), contains('no_class'));

    // grades: two streams in the grade
    final g = await maker('grades');
    final grade = g.fields.firstWhere((f) => f.key == 'grades').def;
    final r1 = await make('grades', {...g.defaults(), 'streams': 2});
    expect(r1.made, greaterThan(0));
    await arrive('streams', 2);

    // students: 30 percent Islamic names, 60 percent girls, 30 of them: counts exact
    final sm = await maker('students');
    final opts = {...sm.defaults(), 'count': 30, 'names': 30, 'gender': 60, 'class': 'none'};
    final p = await svc.preview(const Make('students'), opts);
    expect(p.total, 30);
    final said = {for (final l in p.lines) l.label.toLowerCase(): l.count};
    expect(said.values.fold<int>(0, (a, b) => a + b), greaterThanOrEqualTo(30), reason: '${p.lines.map((l) => '${l.label} ${l.count}')}');
    expect(p.lines.map((l) => l.label.toLowerCase()).join(' '), allOf(contains('girl'), contains('boy')));
    expect(said.entries.firstWhere((e) => e.key.contains('girl')).value, 18);
    expect(said.entries.firstWhere((e) => e.key.contains('boy')).value, 12);
    expect(p.sample, isNotEmpty);
    final r2 = await make('students', opts);
    expect(r2.made, 30);
    await arrive('students', 30);
    expect(n('students', 'gender = 1'), 18, reason: '60 percent girls');
    expect(n('students', 'gender = 0'), 12);

    // placing them in the classes
    expect(n('placements'), 0, reason: 'admitted with no class');
    final pl = await maker('placements');
    expect(pl.ready, isTrue, reason: '${pl.needs.map((x) => x.code + x.message)}');
    await make('placements', {...pl.defaults(), 'count': 30});
    await arrive('placements', 30);

    // invoices are refused without a fee structure (the school names the missing maker), then everything in order
    final inv0 = await maker('invoices');
    expect(inv0.ready, isFalse);
    expect(inv0.needs.map((x) => x.maker), contains('structures'));
    final refused = await svc.run(const Make('invoices'), inv0.defaults());
    expect(refused.error, isNotNull, reason: 'refused, plainly');
    expect(refused.error, isNot(contains('ApiError')));
    expect(n('invoices'), 0);

    final tm = await maker('terms');
    await make('terms', {...tm.defaults(), 'count': 1});
    await arrive('terms', 1);
    final stm = await maker('structures');
    expect(stm.ready, isTrue, reason: '${stm.needs.map((x) => x.message)}');
    await make('structures', {...stm.defaults(), 'term': stm.fields.firstWhere((f) => f.key == 'term').choices.first.id});
    await until(() => n('structures') > 0 && n('invoices') >= 30, what: 'structures and the invoices their publishing made reach the app', seconds: 60);
    final billed = n('invoices');
    // students admitted after that have no invoice yet: the invoices maker bills them
    await make('students', {...(await maker('students')).defaults(), 'count': 5});
    await arrive('students', 35);
    final im = await maker('invoices');
    expect(im.ready, isTrue, reason: '${im.needs.map((x) => x.message)}');
    final structure = im.fields.firstWhere((f) => f.key == 'structure');
    await make('invoices', {...im.defaults(), 'structure': structure.choices.first.id, 'students': 5});
    await until(() => n('invoices') == billed + 5, what: 'invoices reach the app', seconds: 60);
    final paym = await maker('payments');
    expect(paym.ready, isTrue, reason: '${paym.needs.map((x) => x.message)}');
    await make('payments', {...paym.defaults(), 'invoices': 5});
    await until(() => n('payments') > 0, what: 'payments reach the app', seconds: 60);

    // what was made is listed, newest first, each with its count
    final made = await svc.made();
    expect(made.map((x) => x.kind), containsAll(['grades', 'students', 'structures', 'invoices', 'payments']));
    expect(made.where((x) => x.kind == 'students').map((x) => x.made).toList()..sort(), [5, 30]);

    // the structures cannot be taken back while invoices were made from them: a plain message
    final structuresRun = made.firstWhere((x) => x.kind == 'structures');
    final why = await svc.undo(structuresRun.run);
    expect(why, isNotNull, reason: 'depends');
    expect(n('structures'), greaterThan(0));
    // in the other order it works
    for (final k in ['payments', 'invoices', 'structures']) {
      final run = (await svc.made()).firstWhere((x) => x.kind == k);
      expect(await svc.undo(run.run), isNull, reason: k);
    }
    await until(() => n('payments') == 0 && n('invoices') == 0 && n('structures') == 0, what: 'undo reaches the app', seconds: 60);
    expect(n('students'), 35, reason: 'what was not taken back stays');

    // clear takes the rest
    expect(await svc.clear(), isNull);
    await until(() => n('students') == 0 && n('streams') == 0 && n('placements') == 0, what: 'clear reaches the app', seconds: 60);
    expect(await svc.made(), isEmpty);
    expect(grade, isNotNull);
    await m.device.sync.close();
  });
}
