// Drawn portraits of made-up people of Test schools: the school sends an SVG where a photo would be; the app turns it into a PNG once and keeps
// it like a photo, shows it in lists and on id cards, asks only where it should, and an app that cannot show an SVG shows initials, with no error
// and no asking again.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' show ApiClient, DetailHero, Tokens;
import 'package:eduxal_school/api.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/idcard/idcard_data.dart';
import 'package:eduxal_school/idcard/idcard_faces.dart' show IdSide;
import 'package:eduxal_school/idcard/idcard_pdf.dart';
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/testing/drawn_pictures.dart';
import 'package:eduxal_school/screens/student_page.dart' show StudentPage;
import 'package:eduxal_school/ui/person_row.dart' show PersonKind, PersonPhoto;
import 'package:eduxal_school/ui/photo.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart' as m hide Icons;

import 'support/harness.dart';
import 'support/idcard_kit.dart' show sampleCard;
import 'support/shell_kit.dart' show startShellTests;

/// What the school draws, in the kinds of things it uses: gradients, a blur, a clip and a mask, in its own view box (328 by 410).
const svg = '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="36 48 328 410"><defs><linearGradient id="p1b" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#e6f0f7"/><stop offset="1" stop-color="#a9bccb"/></linearGradient>
<radialGradient id="p1f" cx=".46" cy=".38" r=".68"><stop offset="0" stop-color="#b38058"/><stop offset=".62" stop-color="#8a5a3c"/><stop offset="1" stop-color="#5a3826"/></radialGradient>
<filter id="p1s"><feGaussianBlur stdDeviation="5"/></filter><clipPath id="p1c"><path d="M200 120C260 120 280 160 280 219C280 270 240 312 200 320C160 312 120 270 120 219C120 160 140 120 200 120Z"/></clipPath>
<mask id="p1m"><rect width="400" height="500" fill="#fff"/><path d="M150 340L200 440L250 340Z" fill="#000"/></mask></defs>
<rect width="400" height="500" fill="url(#p1b)"/><path d="M60 500C70 400 120 360 200 350C280 360 330 400 340 500Z" fill="#1f3a5f" mask="url(#p1m)"/>
<path d="M200 120C260 120 280 160 280 219C280 270 240 312 200 320C160 312 120 270 120 219C120 160 140 120 200 120Z" fill="url(#p1f)"/><g clip-path="url(#p1c)"><ellipse cx="160" cy="257" rx="22" ry="14" fill="#c4553d" opacity=".3" filter="url(#p1s)"/></g>
<circle cx="165" cy="219" r="9" fill="#2c1810"/><circle cx="235" cy="219" r="9" fill="#2c1810"/></svg>''';
final svgBytes = Uint8List.fromList(svg.codeUnits);

var _apiSet = false;
var _rested = false;
final calls = <String>[];
Future<http.Response> Function(http.Request) handler = (r) async => http.Response('{}', 404);

Future<SchoolCtx> school(WidgetTester t, {bool test = true}) async {
  await startShellTests(t);
  final s = await memorySchool(test: test, online: false);
  if (!_apiSet) {
    _apiSet = true;
    await session.tokens.set(const Tokens(access: 'a', refresh: 'r', expires: 0));
    api = SchoolApi(ApiClient(base: 'http://x', tokens: session.tokens, client: MockClient((r) {
      calls.add('${r.method} ${r.url.path}');
      return handler(r);
    })));
  }
  if (!_rested) {
    _rested = true;
    await t.pump(const Duration(seconds: 11)); // the session's own first timer
  }
  forgetPictures();
  final photos = Directory('${session.dir}/photos');
  if (photos.existsSync()) photos.deleteSync(recursive: true);
  calls.clear();
  handler = (r) async => http.Response('{"error":"not_found"}', 404, headers: {'content-type': 'application/json'});
  return s;
}

http.Response drawing() => http.Response.bytes(svgBytes, 200, headers: {'content-type': 'image/svg+xml; charset=utf-8'});

/// Real time for the files, the isolate that reads the SVG and the picture that is drawn.
Future<void> until(WidgetTester t, bool Function() ok) async {
  for (var i = 0; i < 80 && !ok(); i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pump();
  }
}

/// Until the school is not being asked for anything new (pictures still waiting their turn are fetched too).
Future<void> quiet(WidgetTester t) async {
  var last = -1, still = 0;
  for (var i = 0; i < 300 && still < 6; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await t.pump();
    still = calls.length == last ? still + 1 : 0;
    last = calls.length;
  }
}

bool isPng(List<int> b) => b.length > 8 && b[0] == 137 && b[1] == 80 && b[2] == 78 && b[3] == 71;
Future<ui.Image> decode(Uint8List b) async => (await (await ui.instantiateImageCodec(b)).getNextFrame()).image;

void main() {
  drawnToolTests();
  test('what is an SVG and what is a photo', () {
    expect(looksLikeSvg(svgBytes), isTrue);
    expect(looksLikeSvg(Uint8List.fromList('  \n<?xml version="1.0"?><svg xmlns="x"/>'.codeUnits)), isTrue);
    expect(looksLikeSvg(Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10, 0, 0])), isFalse);
    expect(looksLikeSvg(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0, 0x10, 0x4A, 0x46])), isFalse);
    expect(looksLikeSvg(Uint8List(0)), isFalse);
    expect(looksLikeSvg(Uint8List.fromList('{"error":"not_found"}'.codeUnits)), isFalse);
  });

  testWidgets('a drawing becomes a PNG of the picture\'s own shape, with something in it', (t) async {
    final png = (await t.runAsync(() => portraitPng(svgBytes)))!;
    expect(isPng(png), isTrue);
    final image = (await t.runAsync(() => decode(png)))!;
    expect(image.width, 320);
    expect(image.height, 400, reason: '328 by 410 units, as the school draws it');
    final px = (await t.runAsync(() => image.toByteData(format: ui.ImageByteFormat.rawRgba)))!;
    final seen = <int>{};
    for (var i = 0; i < px.lengthInBytes; i += 4 * 97) {
      seen.add(px.getUint32(i));
    }
    expect(seen.length, greaterThan(20), reason: 'a picture, not a blank');
    expect(px.getUint8(3), 255, reason: 'the corner has the backdrop, not nothing');
    final small = (await t.runAsync(() async => decode(await portraitPng(svgBytes, width: 160))))!;
    expect(small.width, 160);
  });

  test('the last part of a path, on any system', () {
    expect(fileNameOf('/data/photos/s/abc-123'), 'abc-123');
    expect(fileNameOf(r'C:\\Users\\x\\photos\\s\\abc-123'), 'abc-123');
    expect(fileNameOf(r'C:\\Users/x\\photos/abc-1'), 'abc-1');
    expect(fileNameOf('plain'), 'plain');
  });

  group('a drawing an older app kept as the photo file', () {
    testWidgets('a student: turned into a picture once, kept again, shown, nothing asked for', (t) async {
      final s = await school(t);
      final id = idOf(64), hex = hexOf(id);
      final now = DateTime.now().millisecondsSinceEpoch;
      insertRow(s.db, 'students', {'id': id, 'name': 'Amina Hassan Ali', 'number': 12, 'gender': 1, 'status': 0, 'created': now, 'updated': now, 'photo': now});
      final file = File('${session.dir}/photos/${s.id}/$hex-$now')..createSync(recursive: true);
      file.writeAsBytesSync(svgBytes);
      await pumpPage(t, s, StudentPhoto(student: hex, name: 'Amina Hassan Ali', size: 72), settle: false);
      await until(t, () => find.byType(Image).evaluate().isNotEmpty);
      expect(find.byType(Image), findsOneWidget, reason: 'the picture, not the initials for ever');
      expect(find.text('AA'), findsNothing);
      expect(isPng(file.readAsBytesSync()), isTrue, reason: 'kept again as a picture');
      expect(calls, isEmpty);
      // the id card gets the picture too
      forgetPictures();
      final card = (await t.runAsync(() => studentPhotoBytes(s.id, hex, now)))!;
      expect(isPng(card), isTrue);
      expect(t.takeException(), isNull);
    });

    testWidgets('a kept drawing is a picture in the list, on the student\'s page and on the id card', (t) async {
      final s = await school(t);
      final id = idOf(67), hex = hexOf(id);
      final now = DateTime.now().millisecondsSinceEpoch;
      insertRow(s.db, 'students', {'id': id, 'name': 'Amina Hassan Ali', 'number': 15, 'gender': 1, 'status': 0, 'created': now, 'updated': now, 'photo': now});
      final file = File('${session.dir}/photos/${s.id}/$hex-$now')..createSync(recursive: true);
      file.writeAsBytesSync(svgBytes);
      // the list
      await pumpPage(t, s, Column(children: [PersonPhoto(kind: PersonKind.student, id: hex, name: 'Amina Hassan Ali', stamp: now)]), settle: false);
      await until(t, () => isPng(file.readAsBytesSync()) && find.byType(Image).evaluate().isNotEmpty);
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('AA'), findsNothing);
      // the student's page
      file.writeAsBytesSync(svgBytes);
      forgetPictures();
      await pumpPage(t, s, StudentPage(student: hex), settle: false, size: const Size(390, 844));
      await until(t, () => isPng(file.readAsBytesSync()) && find.byType(Image).evaluate().isNotEmpty);
      expect(isPng(file.readAsBytesSync()), isTrue);
      expect(find.descendant(of: find.byType(DetailHero), matching: find.byType(Image)), findsOneWidget, reason: 'the head of the page shows the picture, not the initials');
      // the id card
      file.writeAsBytesSync(svgBytes);
      forgetPictures();
      final bytes = (await t.runAsync(() => studentPhotoBytes(s.id, hex, now)))!;
      expect(isPng(bytes), isTrue);
      expect(t.takeException(), isNull);
    });

    testWidgets('a kept drawing that cannot be drawn is taken away and the picture asked for again', (t) async {
      final s = await school(t);
      final id = idOf(65), hex = hexOf(id);
      final now = DateTime.now().millisecondsSinceEpoch;
      insertRow(s.db, 'students', {'id': id, 'name': 'Brian Kamau', 'number': 13, 'gender': 0, 'status': 0, 'created': now, 'updated': now, 'photo': now});
      final file = File('${session.dir}/photos/${s.id}/$hex-$now')..createSync(recursive: true);
      file.writeAsBytesSync('<svg xmlns="http://www.w3.org/2000/svg"><path d="M0 0 L'.codeUnits);
      handler = (r) async => r.url.path.endsWith('/files/students/$hex/photo') ? drawing() : http.Response('{}', 404);
      await pumpPage(t, s, StudentPhoto(student: hex, name: 'Brian Kamau', size: 72), settle: false);
      await until(t, () => find.byType(Image).evaluate().isNotEmpty);
      expect(find.byType(Image), findsOneWidget);
      expect(calls.length, 1);
      expect(isPng(file.readAsBytesSync()), isTrue);
    });

    testWidgets('a colleague, a made-up person and the signed-in person', (t) async {
      final s = await school(t);
      insertRow(s.db, 'users', {'id': idOf(76), 'name': 'Has Photo', 'phone': '+254700000076', 'photo': 5});
      final other = hexOf(idOf(76));
      final kept = File('${session.dir}/photos/people/$other-5')..createSync(recursive: true);
      kept.writeAsBytesSync(svgBytes);
      await pumpPage(t, s, UserPhoto(user: other, name: 'Has Photo'), settle: false);
      await until(t, () => isPng(kept.readAsBytesSync()) && find.byType(Image).evaluate().isNotEmpty);
      expect(find.byType(Image), findsOneWidget);
      expect(isPng(kept.readAsBytesSync()), isTrue);
      expect(calls, isEmpty);

      insertRow(s.db, 'users', {'id': idOf(77), 'name': 'Kareem Suleiman Abubakar', 'phone': '+99900000077', 'photo': null});
      final made = hexOf(idOf(77));
      final drawn = File('${session.dir}/photos/people/drawn-${s.id}-$made')..createSync(recursive: true);
      drawn.writeAsBytesSync(svgBytes);
      await pumpPage(t, s, UserPhoto(user: made, name: 'Kareem Suleiman Abubakar'), settle: false);
      await until(t, () => isPng(drawn.readAsBytesSync()) && find.byType(Image).evaluate().isNotEmpty);
      expect(find.byType(Image), findsOneWidget);
      expect(isPng(drawn.readAsBytesSync()), isTrue);
      expect(calls, isEmpty);

      session.setAccount({'id': hexOf(idOf(78)), 'name': 'Me Myself', 'photo': 9});
      final mine = File('${session.dir}/photos/me-9')..createSync(recursive: true);
      mine.writeAsBytesSync(svgBytes);
      await pumpPage(t, s, const MyPhoto(size: 60), settle: false);
      await until(t, () => isPng(mine.readAsBytesSync()) && find.byType(Image).evaluate().isNotEmpty);
      expect(find.byType(Image), findsOneWidget);
      expect(isPng(mine.readAsBytesSync()), isTrue);
      expect(t.takeException(), isNull);
    });

    testWidgets('clearing out an older picture works with either kind of path', (t) async {
      final s = await school(t);
      final id = idOf(66), hex = hexOf(id);
      insertRow(s.db, 'students', {'id': id, 'name': 'Old Stamp', 'number': 14, 'gender': 0, 'status': 0, 'created': 1, 'updated': 1, 'photo': 2});
      final dir = Directory('${session.dir}/photos/${s.id}')..createSync(recursive: true);
      File('${dir.path}/$hex-1').writeAsBytesSync([1, 2, 3]);
      handler = (r) async => drawing();
      await pumpPage(t, s, StudentPhoto(student: hex, name: 'Old Stamp', size: 50), settle: false);
      await until(t, () => find.byType(Image).evaluate().isNotEmpty);
      expect(dir.listSync().map((f) => fileNameOf(f.path)).toList(), ['$hex-2'], reason: 'the older stamp is gone, the new one is kept');
    });
  });

  testWidgets('a made-up student: the drawing is fetched once, kept as a PNG, shown as a photo', (t) async {
    final s = await school(t);
    final id = idOf(61), hex = hexOf(id);
    final now = DateTime.now().millisecondsSinceEpoch;
    insertRow(s.db, 'students', {'id': id, 'name': 'Amina Hassan Ali', 'number': 9, 'gender': 1, 'status': 0, 'created': now, 'updated': now, 'photo': now});
    handler = (r) async => r.url.path.endsWith('/files/students/$hex/photo') ? drawing() : http.Response('{}', 404);
    await pumpPage(t, s, StudentPhoto(student: hex, name: 'Amina Hassan Ali', size: 72), settle: false);
    await until(t, () => find.byType(Image).evaluate().isNotEmpty);
    expect(find.byType(Image), findsOneWidget, reason: 'the picture, not the initials');
    expect(find.text('AA'), findsNothing);
    expect(calls, ['GET /schools/${s.id}/files/students/$hex/photo']);
    final kept = Directory('${session.dir}/photos/${s.id}').listSync().whereType<File>().single;
    expect(isPng(kept.readAsBytesSync()), isTrue, reason: 'what is kept is a PNG, as a photo is');
    expect(kept.path.endsWith('$hex-$now'), isTrue);
    // shown again (a list scrolled back): from the device, not asked for again
    await pumpPage(t, s, StudentPhoto(student: hex, name: 'Amina Hassan Ali', size: 72), settle: false);
    await until(t, () => find.byType(Image).evaluate().isNotEmpty);
    expect(find.byType(Image), findsOneWidget);
    expect(calls.length, 1);
    // the bytes an id card gets are the PNG too
    final bytes = (await t.runAsync(() => studentPhotoBytes(s.id, hex, now)))!;
    expect(isPng(bytes), isTrue);
    expect(calls.length, 1);
    expect(t.takeException(), isNull);
  });

  testWidgets('a drawing that cannot be drawn is initials, and it is not asked for again', (t) async {
    final s = await school(t);
    final id = idOf(62), hex = hexOf(id);
    final now = DateTime.now().millisecondsSinceEpoch;
    insertRow(s.db, 'students', {'id': id, 'name': 'Brian Kamau', 'number': 10, 'gender': 0, 'status': 0, 'created': now, 'updated': now, 'photo': now});
    handler = (r) async => http.Response.bytes('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 10 10"><path d="M0 0 L'.codeUnits, 200);
    for (var i = 0; i < 3; i++) {
      await pumpPage(t, s, StudentPhoto(student: hex, name: 'Brian Kamau', size: 72), settle: false);
      await until(t, () => false);
    }
    expect(find.text('BK'), findsOneWidget);
    expect(calls.length, 1, reason: 'a picture that cannot be drawn is not fetched again and again');
    expect(t.takeException(), isNull);
  });

  testWidgets('a photo is still a photo', (t) async {
    final s = await school(t);
    final id = idOf(63), hex = hexOf(id);
    final now = DateTime.now().millisecondsSinceEpoch;
    insertRow(s.db, 'students', {'id': id, 'name': 'Real Kid', 'number': 11, 'gender': 0, 'status': 0, 'created': now, 'updated': now, 'photo': now});
    final jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0, 1, 2, 3]);
    handler = (r) async => http.Response.bytes(jpeg, 200, headers: {'content-type': 'image/jpeg'});
    await pumpPage(t, s, StudentPhoto(student: hex, name: 'Real Kid', size: 72), settle: false);
    await until(t, () => Directory('${session.dir}/photos/${s.id}').existsSync() && Directory('${session.dir}/photos/${s.id}').listSync().whereType<File>().any((f) => f.lengthSync() == jpeg.length));
    expect(Directory('${session.dir}/photos/${s.id}').listSync().whereType<File>().single.readAsBytesSync(), jpeg, reason: 'kept exactly as sent');
    expect(t.takeException(), isNull);
  });

  testWidgets('an app that cannot show an SVG (the last release has no such code): initials, no error, no second request', (t) async {
    final s = await school(t);
    // The last release's widgets, as they are: a photo the codec cannot read falls back to the initials.
    var failed = 0;
    await pumpPage(t, s, Image.memory(svgBytes, width: 72, height: 72, errorBuilder: (_, _, _) {
      failed++;
      return const Text('initials');
    }));
    await t.pump();
    expect(find.text('initials'), findsOneWidget);
    expect(failed, greaterThan(0));
    expect(t.takeException(), isNull, reason: 'a photo that cannot be decoded is not an error');
    // and the id card of the last release, unchanged: every design, both sides, with the drawing as the photo
    final card = sampleCard(photo: svgBytes, name: 'Amina Hassan Ali');
    for (var d = 0; d < idDesigns.length; d++) {
      for (final side in IdSide.values) {
        final png = await t.runAsync(() => renderIdFace(card, IdSetting(design: d, colors: const [ui.Color(0xFF1F4E8C)]), side, design: d));
        expect(isPng(png!), isTrue, reason: '${idDesigns[d].name} $side');
      }
    }
    expect(t.takeException(), isNull);
  });

  group('made-up staff, teachers and guardians', () {
    Future<void> addUser(SchoolCtx s, int n, String name, String phone, {int? photo}) =>
        Future.sync(() => insertRow(s.db, 'users', {'id': idOf(n), 'name': name, 'phone': phone, 'photo': photo}));

    testWidgets('a Test school asks the school for the picture of a made-up person, once, and keeps it', (t) async {
      final s = await school(t);
      await addUser(s, 71, 'Kareem Suleiman Abubakar', '+99900000012');
      final hex = hexOf(idOf(71));
      handler = (r) async => r.url.path.endsWith('/files/users/$hex/photo') ? drawing() : http.Response('{}', 404);
      await pumpPage(t, s, UserPhoto(user: hex, name: 'Kareem Suleiman Abubakar'), settle: false);
      await until(t, () => find.byType(Image).evaluate().isNotEmpty);
      expect(find.byType(Image), findsOneWidget);
      expect(calls, ['GET /schools/${s.id}/files/users/$hex/photo'], reason: 'the school, never the platform');
      expect(isPng(File('${session.dir}/photos/people/drawn-${s.id}-$hex').readAsBytesSync()), isTrue);
      await pumpPage(t, s, UserPhoto(user: hex, name: 'Kareem Suleiman Abubakar'), settle: false);
      await until(t, () => find.byType(Image).evaluate().isNotEmpty);
      expect(calls.length, 1);
      expect(t.takeException(), isNull);
    });

    testWidgets('nobody is asked for who has a real number, a photo of their own, or is in an ordinary school', (t) async {
      final s = await school(t);
      await addUser(s, 72, 'Real Teacher', '+254722000111');
      await addUser(s, 73, 'Has Photo', '+99900000013', photo: 5);
      handler = (r) async => http.Response.bytes(svgBytes, 200);
      await pumpPage(t, s, Column(children: [UserPhoto(user: hexOf(idOf(72)), name: 'Real Teacher'), UserPhoto(user: hexOf(idOf(73)), name: 'Has Photo')]), settle: false);
      await until(t, () => false);
      expect(calls, ['GET /users/${hexOf(idOf(73))}/photo'], reason: 'a real number is not asked for; a platform photo is asked for at the platform, as before');
      final plain = await school(t, test: false);
      await addUser(plain, 74, 'Made Up Looking', '+99900000014');
      await pumpPage(t, plain, UserPhoto(user: hexOf(idOf(74)), name: 'Made Up Looking'), settle: false);
      await until(t, () => false);
      expect(calls, isEmpty, reason: 'an ordinary school asks for nothing');
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('a person the school does not draw (404) is asked for once in a session', (t) async {
      final s = await school(t);
      await addUser(s, 75, 'Joined Person', '+99900000015');
      final hex = hexOf(idOf(75));
      for (var i = 0; i < 4; i++) {
        await pumpPage(t, s, UserPhoto(user: hex, name: 'Joined Person'), settle: false);
        await until(t, () => false);
      }
      expect(calls.length, 1, reason: 'initials, and not asked again');
      expect(find.text('JP'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });

  testWidgets('a list of 1,500 made-up students: only what is on the screen is asked for, and it scrolls', (t) async {
    final s = await school(t);
    final now = DateTime.now().millisecondsSinceEpoch;
    final hexes = <String>[];
    for (var i = 0; i < 1500; i++) {
      final id = Uint8List(12)..buffer.asByteData().setUint32(8, 100000 + i);
      hexes.add(hexOf(id));
      insertRow(s.db, 'students', {'id': id, 'name': 'Student Number$i', 'number': 100 + i, 'gender': i % 2, 'status': 0, 'created': now, 'updated': now, 'photo': now});
    }
    handler = (r) async => drawing();
    final scroll = ScrollController();
    await pumpPage(t, s, m.Material(child: ListView.builder(controller: scroll, itemExtent: 80, itemCount: 1500, itemBuilder: (c, i) => m.ListTile(leading: StudentPhoto(student: hexes[i], name: 'Student Number$i', size: 56), title: Text('Student Number$i')))), settle: false);
    await until(t, () => false);
    final first = calls.length;
    expect(first, lessThan(25), reason: 'the rows on the screen, not the 1,500');
    expect(find.byType(Image), findsWidgets);
    final watch = Stopwatch()..start();
    for (var i = 0; i < 15; i++) {
      scroll.jumpTo((scroll.offset + 900).clamp(0, scroll.position.maxScrollExtent));
      await t.pump(const Duration(milliseconds: 16));
    }
    await quiet(t);
    final far = calls.length;
    expect(far, lessThan(1000), reason: 'about the rows that went by, never all 1,500');
    scroll.jumpTo(0);
    await t.pump(const Duration(milliseconds: 16));
    await quiet(t);
    expect(find.byType(Image).evaluate().length, greaterThan(5), reason: 'the first rows show their pictures');
    expect(calls.length, far, reason: 'rows seen before come from the device');
    expect(find.byType(Image), findsWidgets);
    expect(t.takeException(), isNull);
    debugPrint('  15 jumps through a list of 1,500: ${watch.elapsedMilliseconds} ms, $first pictures asked for on opening, $far after the jumps');
    scroll.dispose();
  });
}

// "Add drawn pictures" in the Test tools.
void drawnToolTests() {
  testWidgets('Add drawn pictures: how many, all of them, or chosen ones', (t) async {
    final s = await school(t);
    s.sync.onlineNow.value = true;
    final now = DateTime.now().millisecondsSinceEpoch;
    for (var i = 0; i < 3; i++) {
      insertRow(s.db, 'students', {'id': idOf(90 + i), 'name': 'Kid Number$i', 'number': 20 + i, 'gender': 0, 'status': 0, 'created': now, 'updated': now, 'photo': null});
    }
    final sent = <String>[];
    var missing = 3;
    Future<Map<String, dynamic>> call(String m, String p, [Map<String, dynamic>? b]) async {
      sent.add('$m $p ${b ?? ''}');
      if (m == 'GET') return {'missing': missing};
      final n = b?['students'] == null ? missing : (b!['students'] as List).length;
      missing -= n;
      return {'added': n, 'skipped': 0};
    }

    await pumpPage(t, s, m.Material(child: DrawnPictures(call: call)));
    expect(find.text('3 students have no picture'), findsOneWidget);
    await t.tap(find.text('Choose students'));
    await t.pumpAndSettle();
    await t.tap(find.text('Kid Number1'));
    await t.pump();
    await t.tap(find.text('Add 1'));
    await t.pumpAndSettle();
    expect(sent.any((x) => x.startsWith('POST portraits') && x.contains('students')), isTrue);
    expect(find.text('2 students have no picture'), findsOneWidget);
    await t.tap(find.text('Add to all'));
    await t.pumpAndSettle();
    expect(find.text('Every student has a picture'), findsOneWidget);
    expect(find.text('Add to all'), findsNothing, reason: 'nothing left to add, no button');
    await t.pump(const Duration(seconds: 10));
    expect(drawnPicturesWords(0, 0), 'Nobody needed a picture.');
    expect(drawnPicturesWords(1, 2), 'One picture added; 2 students could not have one.');
    expect(t.takeException(), isNull);
  });
}
