// Pictures of the work page, CHECK and making work (phone and wide, real fonts), for looking at: only when SHOTS names a folder
// (SHOTS=/some/folder flutter test test/work_shots_test.dart). Not kept in the repository.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' show toastHost;
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/classes_scan.dart';
import 'package:eduxal_school/screens/classes_work.dart';
import 'package:eduxal_school/ui/kit.dart' show forgetOpenDialogs;
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/work/check_page.dart';
import 'package:eduxal_school/work/draft.dart';
import 'package:eduxal_school/work/work_page.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'check_draft_test.dart' show Bank, bank;
import 'support/class_school.dart';

Future<void> loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final l = FontLoader(family)..addFont(Future.value(ByteData.view(bytes.buffer)));
  await l.load();
}

const _all = [('assessments', 'list'), ('assessments', 'view'), ('assessments', 'create'), ('assessments', 'edit'), ('assessments', 'delete'), ('results', 'view'), ('results', 'scan'), ('results', 'score'), ('results', 'release'), ('results', 'absent'), ('results', 'accept'), ('results', 'repin'), ('results', 'list'), ('results', 'pin'), ('answers', 'mark'), ('comments', 'send')];

void main() {
  final out = Platform.environment['SHOTS'];
  if (out == null) {
    test('pictures are only made when SHOTS is set', () {}, skip: true);
    return;
  }
  setUpAll(() async {
    await loadFont('packages/eduxal_core/Inter', '../../packages/eduxal_core/fonts/Inter.ttf');
    await loadFont('packages/eduxal_core/PlusJakartaSans', '../../packages/eduxal_core/fonts/PlusJakartaSans.ttf');
    final lucide = '${Platform.environment['HOME'] ?? '/root'}/.pub-cache/hosted/pub.dev/lucide_icons_flutter-4.0.5/assets';
    await loadFont('packages/lucide_icons_flutter/Lucide', '$lucide/lucide.ttf');
    for (final w in [100, 200, 300, 400, 500, 600]) {
      await loadFont('packages/lucide_icons_flutter/Lucide$w', '$lucide/build_font/LucideVariable-w$w.ttf');
    }
    await loadFont('Roboto', '../../packages/eduxal_core/fonts/Inter.ttf');
    contentStoreFor = (_) => Bank(bank);
  });

  final key = GlobalKey();
  final item = hexOf(cid(70));

  Future<SchoolCtx> school({bool shared = false, int state = 0}) async {
    final s = await classSchool(role: 'teacher', grants: _all, work: false, girls: 14, boys: 16, history: false);
    s.sync.onlineNow.value = true;
    final now = DateTime.now().millisecondsSinceEpoch;
    ins(s.db, 'assessments', {'id': cid(70), 'allocation': cid(40), 'item': cid(31), 'kind': 0, 'title': 'Fractions quiz I', 'marks': 20, 'minutes': 30, 'due': now + day, 'created': now, 'updated': now, 'shared': shared ? 1 : 0, if (state > 0) 'accepted': now});
    if (state >= 2) {
      void page(int st, int n, int of, {int status = 1, int? problem}) => ins(s.db, 'sheets', {'id': cid(2000 + st * 10 + n), 'scan': cid(3000 + st), 'item': cid(70), 'student': cid(100 + st), 'page': n, 'pages': of, 'questions': 1, 'marks': 20, 'cuts': '[["aa","bb"]]', 'status': status, 'problem': problem, 'staff': cid(3), 'created': now, 'updated': now});
      for (var i = 0; i < 12; i++) {
        page(i, 1, 2, status: 2);
        page(i, 2, 2, status: 2);
        ins(s.db, 'results', {'student': cid(100 + i), 'item': cid(70), 'kind': 0, 'score': 8 + (i * 7) % 12, 'marker': 0, 'status': 1, 'updated': now});
      }
      page(12, 1, 3);
      page(12, 2, 3);
      page(13, 1, 2);
      page(14, 1, 2, status: 3, problem: 1);
      page(15, 1, 2, status: 0);
      ins(s.db, 'absences', {'student': cid(116), 'item': cid(70), 'staff': cid(3), 'created': now});
      ins(s.db, 'answers', {'student': cid(103), 'item': cid(70), 'question': cid(9), 'score': 1, 'marks': 2, 'unsure': 1, 'updated': now});
      ins(s.db, 'sheets', {'id': cid(2900), 'scan': cid(2901), 'item': cid(70), 'page': 2, 'pages': 2, 'cuts': '[]', 'status': 3, 'problem': 2, 'staff': cid(3), 'created': now, 'updated': now});
      sampleSheets(s, item);
    }
    if (state >= 3) {
      for (var i = 0; i < 30; i++) {
        if (s.db.count('SELECT count(*) FROM results WHERE student = ? AND item = ?', [cid(100 + i), cid(70)]) == 0) ins(s.db, 'results', {'student': cid(100 + i), 'item': cid(70), 'kind': 0, 'score': 9 + (i * 5) % 11, 'marker': 1, 'status': 1, 'updated': now});
      }
    }
    return s;
  }

  Future<void> start(WidgetTester t, SchoolCtx s, Widget page, {required Size size, bool dark = false, double text = 1}) async {
    forgetOpenDialogs();
    await t.pumpWidget(const SizedBox());
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(RepaintBoundary(
      key: key,
      child: School(
        ctx: s,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(platformBrightness: dark ? Brightness.dark : Brightness.light, textScaler: TextScaler.linear(text)), child: toastHost(c, w)),
          home: Scaffold(body: page),
        ),
      ),
    ));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> snap(WidgetTester t, String name) async {
    await t.runAsync(() async {
      final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await b.toImage(pixelRatio: 1);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory(out).createSync(recursive: true);
      File('$out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  for (final (label, size) in [('phone', const Size(390, 1500)), ('small', const Size(320, 1500)), ('wide', const Size(1280, 1100))]) {
    testWidgets('$label: the work page in each state, CHECK, making', (t) async {
      await start(t, await school(state: 0), WorkPage(item: item), size: size);
      await snap(t, '$label-1-draft');
      await start(t, await school(state: 1), WorkPage(item: item), size: size);
      await snap(t, '$label-2-ready');
      await start(t, await school(state: 2), WorkPage(item: item), size: size);
      await snap(t, '$label-3-scanning');
      await start(t, await school(state: 2), WorkPage(item: item, tab: 'scans'), size: size);
      await snap(t, '$label-4-scans');
      await start(t, await school(state: 3), WorkPage(item: item), size: size);
      await snap(t, '$label-5-done');
      await start(t, await school(shared: true), CheckPage(item: item), size: size);
      await snap(t, '$label-6-check-same');
      await start(t, await school(), CheckPage(item: item), size: size);
      await snap(t, '$label-7-check-students');
      await start(t, await school(), CheckPage(item: item, student: hexOf(cid(101))), size: size);
      await snap(t, '$label-8-check-one');
      await start(t, await school(), const NewWorkPage(homework: false, step: 2), size: size);
      await snap(t, '$label-9-make-questions');
      await start(t, await school(state: 2), WorkPage(item: item), size: size, text: 2);
      await snap(t, '$label-10-text2');
    });
  }
}
