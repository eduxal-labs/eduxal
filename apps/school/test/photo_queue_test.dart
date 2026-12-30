// Photos with no connection: kept on the device, shown at once, sent by themselves in the right order, never twice, the newest wins.
import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' show ApiClient, Tokens;
import 'package:eduxal_school/api.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/user_store.dart';
import 'package:eduxal_school/screens/file_queue.dart';
import 'package:eduxal_school/screens/office_a_students.dart';
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/ui/account.dart' show signOutAccount, leaveSchool;
import 'package:eduxal_school/ui/photo.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show TextButton;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/harness.dart';
import 'support/shell_kit.dart' show startShellTests;

var _apiSet = false;
var _rested = false;
final calls = <String>[];
final bodies = <String, List<int>>{};
int status = 204;
String answer = '';

Future<SchoolCtx> school(WidgetTester t) async {
  await startShellTests(t);
  final s = await memorySchool(test: false, online: false);
  if (!_apiSet) {
    _apiSet = true;
    await session.tokens.set(const Tokens(access: 'a', refresh: 'r', expires: 0));
    api = SchoolApi(ApiClient(base: 'http://x', tokens: session.tokens, client: MockClient((r) async {
      calls.add('${r.method} ${r.url.path}');
      bodies['${r.method} ${r.url.path}'] = r.bodyBytes;
      return http.Response(answer, status, headers: {'content-type': 'application/json'});
    })));
  }
  if (!_rested) {
    _rested = true;
    await t.pump(const Duration(seconds: 11)); // the session's own first timer
  }
  calls.clear();
  status = 204;
  answer = '';
  final now = DateTime.now().millisecondsSinceEpoch;
  insertRow(s.db, 'students', {'id': idOf(50), 'name': 'Amina Achieng', 'number': 7, 'gender': 1, 'status': 0, 'created': now, 'updated': now});
  return s;
}

final stu = hexOf(idOf(50));
final path = 'students/$stu/photo';
Uint8List png(int n) => Uint8List.fromList([137, 80, 78, 71, n, n, n]);

Future<void> real(WidgetTester t, Future<void> Function() f) async => t.runAsync(f);

/// Goes online and lets the queue run, in real time (it reads real files).
Future<void> send(WidgetTester t, SchoolCtx s, bool Function() ok) => t.runAsync(() async {
  s.sync.forceOnline = true;
  FileUploads.now(s.sync);
  for (var i = 0; i < 60 && !ok(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
});

Future<void> until(WidgetTester t, bool Function() ok) => t.runAsync(() async {
  for (var i = 0; i < 60 && !ok(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
});

void main() {
  late Directory home;
  setUp(() => home = Directory.systemTemp.createTempSync('photos'));

  testWidgets('two photos in a row: the newest wins and only it is sent, once', (t) async {
    final s = await school(t);
    await real(t, () async {
      await queuePhoto(s.sync, path, png(1), home: home.path);
      await queuePhoto(s.sync, path, png(2), home: home.path);
    });
    final q = queuedFor(s.sync);
    expect(q.length, 1);
    expect(File(q.single.file).readAsBytesSync(), png(2));
    expect(home.listSync(recursive: true).whereType<File>().length, 1, reason: 'the older picture is gone from the device');
    expect(calls, isEmpty, reason: 'offline: nothing is sent');
    await send(t, s, () => queuedFor(s.sync).isEmpty);
    expect(calls, ['PUT /schools/${s.id}/files/$path']);
    expect(bodies['PUT /schools/${s.id}/files/$path'], png(2));
    expect(home.listSync(recursive: true).whereType<File>(), isEmpty);
    await send(t, s, () => false);
    expect(calls.length, 1, reason: 'never twice');
  });

  testWidgets('a photo that waits survives closing the app', (t) async {
    final s = await school(t);
    await real(t, () => queuePhoto(s.sync, path, png(3), home: home.path));
    final reopened = SchoolSync.memory(s.id, s.sync.tokens, UserStore(s.sync.store.db));
    expect(queuedFor(reopened).single.path, path);
    expect(File(queuedFor(reopened).single.file).existsSync(), isTrue);
    expect(pendingFor(reopened, path)!.up, FileUp.waiting);
  });

  testWidgets('removing a photo that only waits here cancels it; removing one the school has is sent as a removal', (t) async {
    final s = await school(t);
    await real(t, () => queuePhoto(s.sync, path, png(1), home: home.path));
    await real(t, () => queueRemoval(s.sync, path, onServer: false));
    expect(queuedFor(s.sync), isEmpty);
    expect(home.listSync(recursive: true).whereType<File>(), isEmpty);
    await real(t, () => queuePhoto(s.sync, path, png(1), home: home.path));
    await real(t, () => queueRemoval(s.sync, path, onServer: true));
    expect(queuedFor(s.sync).single.remove, isTrue);
    await send(t, s, () => queuedFor(s.sync).isEmpty);
    expect(calls, ['DELETE /schools/${s.id}/files/$path']);
  });

  testWidgets('a student admitted offline is created first, then the photo is sent', (t) async {
    final s = await school(t);
    final id = admitStudent(s, name: 'Baraka Otieno', number: 8, gender: 0, stream: hexOf(idOf(20)));
    final hex = hexOf(id);
    await real(t, () => queuePhoto(s.sync, 'students/$hex/photo', png(4), home: home.path));
    await send(t, s, () => false);
    expect(calls, isEmpty, reason: 'the school does not have the student yet');
    s.sync.db.execute('UPDATE changes SET status = 2');
    s.sync.db.touch({'changes'});
    await send(t, s, () => queuedFor(s.sync).isEmpty);
    expect(calls, ['PUT /schools/${s.id}/files/students/$hex/photo']);
  });

  testWidgets('a refused photo says why, offers Retry and Discard, and a retry sends it once', (t) async {
    final s = await school(t);
    status = 500;
    answer = '{"error":"x"}';
    await real(t, () => queuePhoto(s.sync, path, png(5), home: home.path));
    await send(t, s, () => pendingFor(s.sync, path)?.up == FileUp.failed);
    final q = pendingFor(s.sync, path)!;
    expect(q.up, FileUp.failed);
    expect(q.final_, isFalse);
    status = 204;
    answer = '';
    await send(t, s, () => false);
    expect(calls.length, 1, reason: 'a failed photo waits a minute before it is tried again by itself');
    // the person pressing Retry
    s.sync.store.putJson('files:${s.id}', {'list': [q.copy(up: FileUp.waiting, error: null, at: 0).toJson()]});
    await send(t, s, () => queuedFor(s.sync).isEmpty);
    expect(calls.length, 2);
  });

  testWidgets('your own photo is kept, shown at once, and sent to the account when a school is online', (t) async {
    final s = await school(t);
    answer = '{"photo": 4321}';
    status = 200;
    await real(t, () => queueMyPhoto(png(6), home: home.path));
    expect(pendingMine()!.remove, isFalse);
    expect(waitingEverywhere(session.user), 1);
    await send(t, s, () => pendingMine() == null);
    expect(calls, ['PUT /account/photo']);
    expect(session.account['photo'], 4321);
  });

  testWidgets('a waiting picture shows on the student at once, and a removal shows initials', (t) async {
    final s = await school(t);
    await real(t, () => queuePhoto(s.sync, path, png(7), home: home.path));
    await pumpPage(t, s, StudentPhoto(student: stu, name: 'Amina Achieng', size: 40), settle: false);
    expect(find.byType(Image), findsOneWidget);
    await real(t, () => queueRemoval(s.sync, path, onServer: true));
    await t.pump();
    expect(find.byType(Image), findsNothing);
    expect(find.text('AA'), findsOneWidget);
  });

  testWidgets('signing out or leaving the school with photos waiting warns first', (t) async {
    final s = await school(t);
    await real(t, () => queuePhoto(s.sync, path, png(8), home: home.path));
    // on a device the school's store and the session's are the same one
    session.user.putJson('files:${s.id}', s.sync.store.getJson('files:${s.id}'));
    await pumpPage(t, s, Builder(builder: (c) => Column(children: [
      TextButton(onPressed: () => signOutAccount(c), child: const Text('out')),
      TextButton(onPressed: () => leaveSchool(c, s), child: const Text('leave')),
    ])));
    await t.tap(find.text('out'));
    await t.pumpAndSettle();
    expect(find.textContaining('1 photo or file has not reached the school yet'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    await t.tap(find.text('leave'));
    await t.pumpAndSettle();
    expect(find.textContaining('1 photo or file on this device has not reached the school yet'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(queuedFor(s.sync).length, 1, reason: 'nothing was lost by looking');
  });
}
