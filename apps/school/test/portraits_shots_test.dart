// Pictures (for looking at; never committed) of drawn portraits as the app shows them: a contact sheet of the drawings after the app has turned them
// into PNGs, then the students list, a student, the staff list and an id card, at phone 390 and wide 1280, with the real theme and fonts.
// Only runs when SHOTS names a folder to write to and PORTRAITS a folder of the school's SVGs with their index.json:
//   SHOTS=/some/folder PORTRAITS=/folder/of/svgs flutter test test/portraits_shots_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' show ApiClient, Tokens, toastHost;
import 'package:eduxal_school/api.dart';
import 'package:eduxal_school/idcard/idcard_data.dart';
import 'package:eduxal_school/idcard/idcard_faces.dart';
import 'package:eduxal_school/idcard/idcard_pdf.dart';
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/ui/photo.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart';
import 'support/idcard_kit.dart';
import 'support/shell_kit.dart' show startShellTests;

void main() {
  final out = Platform.environment['SHOTS'], svgs = Platform.environment['PORTRAITS'];
  if (out == null || svgs == null) {
    test('pictures are only made when SHOTS and PORTRAITS are set', () {}, skip: true);
    return;
  }
  final index = (jsonDecode(File('$svgs/index.json').readAsStringSync()) as List).cast<Map<String, dynamic>>();
  final key = GlobalKey();

  Future<void> shoot(WidgetTester t, Widget page, Size size, String name, {SchoolCtx? school}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final app = MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.noScaling), child: toastHost(c, w)),
      home: Scaffold(body: page),
    );
    await t.pumpWidget(RepaintBoundary(key: key, child: school == null ? app : School(ctx: school, child: app)));
    for (var i = 0; i < 40; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.runAsync(() async {
      final r = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await r.toImage(pixelRatio: 1);
      Directory(out).createSync(recursive: true);
      File('$out/$name.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
    });
  }

  setUpAll(() async {
    await loadFonts();
  });

  testWidgets('contact sheet of the drawings as the app keeps them', (t) async {
    final cards = <Widget>[];
    for (final p in index) {
      final png = (await t.runAsync(() => portraitPng(File('$svgs/${p['file']}').readAsBytesSync())))!;
      cards.add(Container(
        width: 200,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(color: const Color(0xFFFFFFFF), borderRadius: BorderRadius.circular(8)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Image.memory(png, width: 188, height: 235, fit: BoxFit.cover),
          Text(p['name'] as String, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          Text('${p['kind'] == 's' ? 'student' : 'adult'}, ${p['age']} · ${p['sex']}${p['islamic'] == true ? ' · islamic' : ''}', style: const TextStyle(fontSize: 11)),
        ]),
      ));
    }
    await shoot(t, Container(color: const Color(0xFFF4F5F7), padding: const EdgeInsets.all(8), child: SingleChildScrollView(child: Wrap(spacing: 8, runSpacing: 8, children: cards))), const Size(1280, 1100), 'sheet');
  });

  var apiSet = false;
  Future<SchoolCtx> school(WidgetTester t) async {
    await startShellTests(t);
    final s = await memorySchool(test: true, online: false);
    forgetPictures();
    if (!apiSet) {
      apiSet = true;
      await session.tokens.set(const Tokens(access: 'a', refresh: 'r', expires: 0));
      api = SchoolApi(ApiClient(base: 'http://x', tokens: session.tokens, client: MockClient((r) async {
        final path = r.url.path, m = RegExp(r'/files/(?:students|users)/([0-9a-f]{24})/photo$').firstMatch(path);
        final p = m == null ? null : index.where((x) => x['id'] == m.group(1)).firstOrNull;
        if (p == null) return http.Response('{"error":"not_found"}', 404, headers: {'content-type': 'application/json'});
        return http.Response.bytes(File('$svgs/${p['file']}').readAsBytesSync(), 200, headers: {'content-type': 'image/svg+xml'});
      })));
      await t.pump(const Duration(seconds: 11));
    }
    return s;
  }

  for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 800))]) {
    testWidgets('$label: a list of students, a list of staff and an id card with drawn portraits', (t) async {
      final s = await school(t);
      final now = DateTime.now().millisecondsSinceEpoch;
      final kids = index.where((x) => x['kind'] == 's').toList(), adults = index.where((x) => x['kind'] == 'u').toList();
      for (final (i, k) in kids.indexed) {
        insertRow(s.db, 'students', {'id': hexBytes(k['id'] as String), 'name': k['name'], 'number': 100 + i, 'gender': k['sex'] == 'f' ? 1 : 0, 'status': 0, 'created': now, 'updated': now, 'photo': now});
      }
      for (final (i, a) in adults.indexed) {
        insertRow(s.db, 'users', {'id': hexBytes(a['id'] as String), 'name': a['name'], 'phone': '+9990000${i + 10}00'.substring(0, 12), 'photo': null});
      }
      Widget row(Widget face, String title, String sub) => Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), child: Row(children: [face, const SizedBox(width: 12), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)), Text(sub, style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)))])]));
      await shoot(t, Container(color: const Color(0xFFFFFFFF), child: ListView(children: [for (final (i, k) in kids.indexed) row(StudentPhoto(student: k['id'] as String, name: k['name'] as String, size: size.width > 800 ? 56 : 72), k['name'] as String, 'Adm. ${100 + i}')])), size, 'students-$label', school: s);
      await shoot(t, Container(color: const Color(0xFFFFFFFF), child: ListView(children: [for (final a in adults) row(UserPhoto(user: a['id'] as String, name: a['name'] as String, size: size.width > 800 ? 56 : 72), a['name'] as String, 'Staff')])), size, 'staff-$label', school: s);
      // one student: the big picture of their page
      final k = kids[1];
      await shoot(t, Container(color: const Color(0xFFFFFFFF), alignment: Alignment.topLeft, padding: const EdgeInsets.all(24), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [StudentPhoto(student: k['id'] as String, name: k['name'] as String, size: size.width > 800 ? 120 : 96), const SizedBox(width: 16), Expanded(child: Text('${k['name']}\nAdm. 101 · Grade 7', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)))])), size, 'student-$label', school: s);
      // the id card, as the app draws it for the screen and for the PDF
      final photo = (await t.runAsync(() async => await studentPhotoBytes(s.id, k['id'] as String, now)))!;
      final card = sampleCard(photo: photo, name: k['name'] as String, number: 101);
      final faces = <ui.Image>[];
      await t.runAsync(() async {
        for (final d in [0, 1, 6]) {
          final png = await renderIdFace(card, IdSetting(design: d, colors: const [Color(0xFF1F4E8C), Color(0xFFF2B705)]), IdSide.front, design: d, width: size.width > 800 ? 520 : 360);
          faces.add((await (await ui.instantiateImageCodec(png)).getNextFrame()).image);
        }
      });
      await shoot(t, Container(color: const Color(0xFFE5E7EB), padding: const EdgeInsets.all(16), child: SingleChildScrollView(child: Wrap(spacing: 12, runSpacing: 12, children: [for (final f in faces) RawImage(image: f)]))), size, 'idcard-$label');
    });
  }
}

Uint8List hexBytes(String hex) => Uint8List.fromList([for (var i = 0; i < hex.length; i += 2) int.parse(hex.substring(i, i + 2), radix: 16)]);
