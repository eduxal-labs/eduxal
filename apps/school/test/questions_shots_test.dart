// Pictures (phone 390 and wide 1280, real fonts) of what a teacher meets when a question is corrected: the work page with its notice, the choice between the two
// versions, the question's tools, the editor, the history and the papers' preview, opened the way a person opens them (by pressing). Also writes the papers as
// PDF files for looking at. Only when SHOTS names a folder (SHOTS=/some/folder flutter test test/questions_shots_test.dart). Not kept in the repository.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' show toastHost;
import 'package:eduxal_school/content/corrections.dart';
import 'package:eduxal_school/content/kept_papers.dart';
import 'package:eduxal_school/content/pins.dart';
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/ui/pdf_preview.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/work/papers_preview.dart';
import 'package:eduxal_school/work/work_page.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/class_school.dart';
import 'support/question_kit.dart';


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
  });
  tearDownAll(() {
    contentStoreFor = ContentStore.new;
    KeptPapers.folderFor = null;
  });

  final key = GlobalKey();
  Future<void> shot(WidgetTester t, String name) async {
    await t.pump(const Duration(milliseconds: 400));
    expect(t.takeException(), isNull, reason: name);
    await t.runAsync(() async {
      final r = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await r.toImage(pixelRatio: 1);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory(out).createSync(recursive: true);
      File('$out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  Future<void> real(WidgetTester t, [int ms = 600]) async {
    for (var i = 0; i < ms ~/ 100; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> press(WidgetTester t, Finder f) async {
    final vertical = find.byWidgetPredicate((w) => w is Scrollable && w.axis == Axis.vertical);
    for (var i = 0; i < 12 && (t.getCenter(f.first).dy > t.view.physicalSize.height - 30 || t.getCenter(f.first).dy < 60); i++) {
      await t.drag(vertical.last, Offset(0, t.getCenter(f.first).dy < 60 ? 300 : -300));
      await t.pump();
    }
    await t.tap(f.first);
    await t.pump();
    await real(t, 800);
  }

  Future<void> back(WidgetTester t) async {
    final nav = t.state<NavigatorState>(find.byType(Navigator).last);
    await nav.maybePop();
    await t.pump();
    await real(t, 400);
  }

  for (final (tag, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 800))]) {
    testWidgets('a corrected question, $tag', (t) async {
      final home = Directory.systemTemp.createTempSync('shotsheld');
      KeptPapers.folderFor = (_) => home;
      final s = await school(can: [...grants, ('results', 'scan'), ('results', 'pages'), ('results', 'pin'), ('results', 'repin'), ('results', 'list'), ('results', 'accept')]);
      s.sync.onlineNow.value = false;
      // a richer question: two parts, the first with options
      final bodyV1 = {
        'stem': 'A tank holds 12 litres. Some water is poured out.',
        'parts': [
          {'label': 'a', 'text': 'How much is left after pouring out 5 litres?', 'marks': 2, 'answer': '7 litres', 'rubric': [{'marks': 2, 'point': 'subtracts 5 from 12 to get 7 litres'}]},
          {'label': 'b', 'text': 'Which fraction of the tank is left?', 'marks': 1, 'options': ['5/12', '7/12', '7/5'], 'answer': 1, 'rubric': [{'marks': 1, 'point': 'chooses B, 7/12'}]},
        ],
      };
      kept.versions['$q/$v1'] = bodyV1;
      s.db.execute("UPDATE assessments SET title = 'Fractions quiz' WHERE 1 = 1");
      contentStoreFor = (_) => kept;
      // the papers were made once before the correction, so the page can say they should be made again
      s.db.execute('UPDATE picks SET pages = 2');
      s.db.touch({'assessments', 'picks'});
      Future<void> open() async {
        await t.pumpWidget(RepaintBoundary(
          key: key,
          child: School(
            ctx: s,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.noScaling), child: toastHost(c, w)),
              home: Scaffold(body: WorkPage(item: item)),
            ),
          ),
        ));
        await real(t, 600);
      }

      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      pdfPageImager = (pdf, page, dpi) async {
        final dir = Directory.systemTemp.createTempSync('rast');
        File('${dir.path}/p.pdf').writeAsBytesSync(pdf);
        await Process.run('pdftoppm', ['-r', '${(dpi * 0.9).round()}', '-f', '${page + 1}', '-l', '${page + 1}', '-png', '${dir.path}/p.pdf', '${dir.path}/o']);
        final png = dir.listSync().whereType<File>().firstWhere((f) => f.path.endsWith('.png')).readAsBytesSync();
        dir.deleteSync(recursive: true);
        final c = await ui.instantiateImageCodec(png);
        return (await c.getNextFrame()).image;
      };
      addTearDown(() => pdfPageImager = (pdf, page, dpi) async => null);

      // 1. the papers are made once (kept), so a later change can be told
      await t.runAsync(() async {
        final spec = workSpec(s, item)!;
        final bytes = await makePapers(s, spec, PaperChoices());
        File('$out/papers-before.pdf').writeAsBytesSync(bytes);
      });
      // 2. the teacher (or a colleague) corrects the question: a new version, the wording and the marks
      final bodyV2 = {
        'stem': 'A tank holds 12 litres. Some water is poured out.',
        'parts': [
          {'label': 'a', 'text': 'How much is left after pouring out 5 litres?', 'marks': 3, 'answer': '7 litres', 'rubric': [{'marks': 1, 'point': 'writes 12 − 5'}, {'marks': 2, 'point': 'subtracts 5 from 12 to get 7 litres', 'accept': ['7 L', 'seven litres']}]},
          {'label': 'b', 'text': 'Which fraction of the whole tank is left?', 'marks': 1, 'options': ['5/12', '7/12', '7/5'], 'answer': 1, 'rubric': [{'marks': 1, 'point': 'chooses B, 7/12'}]},
        ],
      };
      await t.runAsync(() async => expect(await correctQuestion(s, question: q, lesson: lesson, parent: v1, body: bodyV2, kind: 2, difficulty: 2, base: v1), isNull));

      await open();
      await shot(t, 'work-notice-$tag');

      // 3. the choice
      await press(t, find.byKey(const Key('chooseVersion')));
      await shot(t, 'choice-$tag');
      await press(t, find.byKey(Key('use-$q')));
      await shot(t, 'choice-done-$tag');
      await back(t);
      await shot(t, 'work-after-choice-$tag');

      // 4. the questions with their tools, then the editor and the history
      await press(t, find.byTooltip('Questions'));
      await shot(t, 'questions-$tag');
      await press(t, find.byKey(Key('edit-$q')));
      await shot(t, 'editor-$tag');
      t.view.physicalSize = Size(size.width, 2300);
      await real(t, 300);
      await shot(t, 'editor-full-$tag');
      t.view.physicalSize = size;
      await real(t, 300);
      await back(t);
      if (find.text('Leave without saving?').evaluate().isNotEmpty) await press(t, find.text('Leave'));
      await press(t, find.byKey(Key('history-$q')));
      await shot(t, 'history-$tag');
      await press(t, find.byKey(Key('version-${historyOf(s.db, q).first.version}')));
      await shot(t, 'version-$tag');
      await back(t);
      await back(t);
      await back(t);

      // 5. the papers: preview, and the note that they should be made again
      await press(t, find.byKey(const Key('papers')));
      for (var i = 0; i < 100 && find.text('Making the pages').evaluate().isNotEmpty; i++) {
        await real(t, 200);
      }
      await real(t, 800);
      await shot(t, 'preview-$tag');
      await t.runAsync(() async {
        final spec = workSpec(s, item)!;
        File('$out/papers-after.pdf').writeAsBytesSync(await makePapers(s, spec, PaperChoices()));
        File('$out/scheme.pdf').writeAsBytesSync(await makePapers(s, spec, PaperChoices(scope: PaperScope.scheme)));
      });
      await t.pump(const Duration(seconds: 5));
      home.deleteSync(recursive: true);
    });
  }
}
