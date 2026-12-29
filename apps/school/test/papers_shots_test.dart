// Pictures of the Questions page, the PDF choice and the scan page with a paper that is not whole (phone and wide, light and dark, real fonts),
// for looking at: only when SHOTS names a folder (SHOTS=/some/folder flutter test test/papers_shots_test.dart). Not kept in the repository.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:eduxal_core/content.dart';
import 'package:eduxal_core/eduxal_core.dart' show toastHost;
import 'package:eduxal_school/content/compose.dart';
import 'package:eduxal_school/content/demo_content.dart';
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/classes_papers.dart';
import 'package:eduxal_school/screens/classes_scan.dart';
import 'package:eduxal_school/ui/kit.dart' show forgetOpenDialogs;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/class_school.dart';

class _Store extends ContentStore {
  _Store() : super('s');
  @override
  Future<TopicContent> topic(String topic) async => demoTopic(topic);
  @override
  Future<Question> question(String id, String version) async => Question.of(demoVersion('questions', id));
  @override
  Future<Uint8List?> media(String lesson, String media) async => demoMedia(media);
}

Future<void> loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final l = FontLoader(family)..addFont(Future.value(ByteData.view(bytes.buffer)));
  await l.load();
}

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
    contentStoreFor = (_) => _Store();
  });

  final key = GlobalKey();
  Future<SchoolCtx> school() async {
    final s = await classSchool(grants: const [('results', 'view'), ('results', 'pin'), ('results', 'mark'), ('results', 'scan')], work: false);
    final now = DateTime.now().millisecondsSinceEpoch;
    ins(s.db, 'assessments', {'id': cid(70), 'allocation': cid(40), 'item': cid(31), 'kind': 0, 'title': 'Fractions quiz', 'marks': 8, 'due': now + day, 'created': now, 'updated': now});
    List<dynamic> pinned(List<int> qs) => [for (final i in qs) [demoQuestion(i).$1, demoQuestion(i).$2, demoQuestion(i).$3]];
    ins(s.db, 'picks', {'student': cid(100), 'item': cid(70), 'list': jsonEncode(pinned([0, 1, 2, 3])), 'created': 1});
    ins(s.db, 'picks', {'student': cid(101), 'item': cid(70), 'list': jsonEncode(pinned([3, 2, 1, 0])), 'created': 1});
    void sheet(int st, int page, int pages, List<int?> cuts, int status) => ins(s.db, 'sheets', {
      'id': cid(500 + st * 10 + page), 'scan': cid(900 + st), 'item': cid(70), 'student': cid(100 + st), 'page': page, 'pages': pages, 'questions': 4, 'marks': 8,
      'cuts': jsonEncode([for (final c in cuts) c == null ? [null, null] : [demoQuestion(c).$1, demoQuestion(c).$2]]), 'status': status, 'staff': cid(3), 'created': now, 'updated': now,
    });
    sheet(0, 1, 3, [0, 1], 1);
    sheet(0, 3, 3, [null, 3], 1);
    sheet(1, 1, 2, [3, 2], 1);
    sheet(1, 2, 2, [null, 1], 1);
    sheet(2, 1, 1, [0, 1, 2, 3], 2);
    return s;
  }

  Future<void> start(WidgetTester t, Widget Function(SchoolCtx) page, {required Size size, bool dark = false}) async {
    forgetOpenDialogs();
    final s = await school();
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(RepaintBoundary(
      key: key,
      child: School(
        ctx: s,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(platformBrightness: dark ? Brightness.dark : Brightness.light), child: toastHost(c, w)),
          home: Scaffold(body: page(s)),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 600));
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

  for (final (label, size, dark) in [('phone', const Size(390, 844), false), ('phone-dark', const Size(390, 844), true), ('wide', const Size(1280, 800), false)]) {
    testWidgets('$label: questions, the PDF choice, the scan page', (t) async {
      await start(t, (_) => QuestionsPage(item: hexOf(cid(70)), student: hexOf(cid(100))), size: size, dark: dark);
      await snap(t, '$label-1-questions');
      await start(t, (_) => ScanPage(item: hexOf(cid(70))), size: size, dark: dark);
      await snap(t, '$label-2-scan');
      await start(t, (_) => Builder(builder: (c) => Center(child: FilledButton(onPressed: () => askSpace(c, title: 'PDF of the papers'), child: const Text('Open')))), size: size, dark: dark);
      await t.tap(find.text('Open'));
      await t.pump(const Duration(milliseconds: 600));
      await snap(t, '$label-3-pdf');
      await t.tap(find.byKey(const Key('spaceForAnswers')));
      await t.pump(const Duration(milliseconds: 600));
      await snap(t, '$label-4-pdf-compact');
    });
  }
}
