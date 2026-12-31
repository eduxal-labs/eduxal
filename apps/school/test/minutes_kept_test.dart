// What is written in minutes is never lost: a draft written as one text by an older app goes on with every word; a long text is cut, not shortened; and when
// somebody else was quicker (another device started the draft, or published it) what this device wrote without a connection goes into the draft there is, or
// into a draft of the next version. Also: what Finance kept goes when the rights change.
import 'dart:convert';
import 'dart:typed_data';

import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/proto/sync.pb.dart' as pb;
import 'package:eduxal_school/screens/department_work.dart';
import 'package:eduxal_school/screens/minutes_model.dart';
import 'package:eduxal_school/screens/minutes_page.dart';
import 'package:eduxal_school/sync/frames.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/dept_data.dart';
import 'support/harness.dart' show idOf;
import 'support/shell_kit.dart';

final _now = DateTime.now().millisecondsSinceEpoch;
String get _coming => hexOf(D.coming);

MinuteEntry _e(int n, String said, {int pos = 0, int kind = 0, String? who}) => MinuteEntry(id: hexOf(idOf(n)), pos: pos, said: said, kind: kind, who: who, at: _now);

/// A version as it arrives from the school: it takes the place of a row here with the same number.
void _draft(SchoolSync sync, List<int> id, List<int> meeting, {int version = 1, int status = 0, String body = '-', String? decisions}) {
  sync.db.execute('DELETE FROM dept_minutes WHERE meeting = ? AND version = ?', [meeting, version]);
  insertRow(sync.db, 'dept_minutes', {'id': id, 'meeting': meeting, 'version': version, 'body': body, 'decisions': decisions, 'status': status, 'author': D.head, 'created': 1, 'updated': 1});
}

/// The school refuses every waiting write of minutes, oldest first.
void _refuse(SchoolSync sync, String code, {String name = 'write'}) {
  for (final c in sync.db.select('SELECT id, "values" FROM changes WHERE status = 0 ORDER BY created, rowid')) {
    if ((jsonDecode(c['values'] as String) as Map)['name'] != name) continue;
    sync.answerForTest(pb.Result(change: Int64(SchoolSync.changeNo(c['id'])), error: code, message: code), ok: false);
  }
}

/// A frame as the school sends it: version, kind, seq, body.
Uint8List _frame(int kind, List<int> body) => Uint8List.fromList([protocolVersion, kind, 0, 0, 0, 0, 0, 0, 0, 1, ...body]);

List<DeptMinutesWrite> _waiting(SchoolSync sync) => [
  for (final c in sync.db.select('SELECT "values" FROM changes WHERE status = 0 ORDER BY created, rowid'))
    if ((jsonDecode(c['values'] as String) as Map) case final j when j['name'] == 'write') DeptMinutesWrite.fromBuffer(base64.decode(j['args'] as String)),
];

void main() {
  (SchoolSync, SchoolCtx, List<String>, List<String>) open() {
    final sync = deptSync();
    final told = <String>[], kept = <String>[];
    sync.onRefused = (what, why) => told.add(what);
    sync.onKept = kept.add;
    sync.store.putJson('ready:${sync.id}', {'owner': true, 'user': myHex, 'can': const []});
    return (sync, ctxFor(sync), told, kept);
  }

  shellTest('two devices started the same minutes: what was written here goes into the draft there is', (t) async {
    final (sync, s, told, kept) = open();
    final mine = hexOf(idOf(300)), w = MinutesWriter(s, meeting: _coming, minutes: mine);
    w.write(put: [_e(310, 'First words')]);
    w.write(put: [_e(311, 'Second words', pos: 1), _e(312, 'Buy goggles', pos: 2, kind: 2, who: hexOf(D.member))]);
    w.write(put: [_e(310, 'First words, corrected')]);
    w.write(remove: [hexOf(idOf(311))]);
    // the other device's draft arrives, then the refusals
    _draft(sync, idOf(301), D.coming);
    insertRow(sync.db, 'dept_entries', {'id': idOf(320), 'minutes': idOf(301), 'meeting': D.coming, 'pos': 0, 'said': 'Theirs', 'kind': 0, 'at': 1, 'created': 1, 'updated': 1});
    _refuse(sync, 'draft_exists');
    final there = entriesOf(s.db, hexOf(idOf(301)));
    expect(there.map((e) => e.said).toSet(), {'Theirs', 'First words, corrected', 'Buy goggles'}, reason: 'theirs is first, and nothing of ours is lost');
    expect(there.first.said, 'Theirs');
    expect(entriesOf(s.db, mine), isEmpty);
    expect(versionsOf(s.db, _coming).length, 1, reason: 'one draft only');
    expect(tasksOf(s.db, hexOf(idOf(301))).single.what, 'Buy goggles');
    expect(_waiting(sync).every((x) => hexOf(x.id) == hexOf(idOf(301))), isTrue, reason: 'and it is sent to that draft');
    expect(told, isEmpty);
    expect(kept, isNotEmpty);
  });

  shellTest('published on another device meanwhile: what was written goes into a draft of the next version, which starts from the published one', (t) async {
    final (sync, s, told, _) = open();
    final w = MinutesWriter(s, meeting: hexOf(D.held), minutes: hexOf(D.v2));
    w.write(put: [_e(310, 'A late word', pos: 1)]);
    w.write(put: [entriesOf(s.db, hexOf(D.v2)).firstWhere((e) => e.said.startsWith('A draft'))..said = 'The draft entry, corrected']);
    sync.db.execute('UPDATE dept_minutes SET status = 1 WHERE id = ?', [D.v2]);
    _refuse(sync, 'already_published');
    final versions = versionsOf(s.db, hexOf(D.held));
    expect(versions.map((v) => (v.version, v.status)), [(3, 0), (2, 1), (1, 1)]);
    expect(versions.first.entries.map((e) => e.said), ['The draft entry, corrected', 'A late word']);
    expect(versions[1].entries.map((e) => e.said), ['A draft entry of the next version.'], reason: 'the published version is as it was');
    expect(told, isEmpty);
  });

  shellTest('a refusal for another reason is told, as always', (t) async {
    final (sync, s, told, _) = open();
    MinutesWriter(s, meeting: _coming, minutes: hexOf(idOf(300))).write(put: [_e(310, 'Words')]);
    _refuse(sync, 'meeting_called_off');
    expect(told, hasLength(1));
    expect(versionsOf(s.db, _coming), isEmpty);
  });

  shellTest('publishing a draft that went into another one leaves no empty draft behind', (t) async {
    final (sync, s, told, _) = open();
    MinutesWriter(s, meeting: _coming, minutes: hexOf(idOf(300))).write(put: [_e(310, 'Words')]);
    sync.act('dept_minutes', 'publish', DeptMinutesPublish(id: idOf(300)), what: 'Publish', local: (l) => l.put('dept_minutes', {'id': idOf(300), 'status': 1}));
    _draft(sync, idOf(301), D.coming);
    _refuse(sync, 'draft_exists');
    _refuse(sync, 'not_found', name: 'publish');
    expect(versionsOf(s.db, _coming).map((v) => v.id), [hexOf(idOf(301))]);
    expect(told, ['Publish'], reason: 'it was not published, and they are told');
  });

  shellTest('the page that is open follows the draft, and says so when the minutes were published', (t) async {
    final (sync, s, _, _) = open();
    await pumpThemed(t, s, MinutesPage(meeting: _coming));
    _draft(sync, idOf(301), D.coming);
    sync.db.touch({'dept_minutes'});
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('who-whole')));
    await t.pump();
    await t.enterText(find.byType(TextField).last, 'Into their draft');
    await t.pump();
    await t.tap(find.byTooltip('Add'));
    await t.pumpAndSettle();
    expect(entriesOf(s.db, hexOf(idOf(301))).map((e) => e.said), ['Into their draft']);
    sync.db.execute('UPDATE dept_minutes SET status = 1 WHERE id = ?', [idOf(301)]);
    sync.db.touch({'dept_minutes'});
    await t.pumpAndSettle();
    expect(find.textContaining('published meanwhile'), findsOneWidget);
    expect(find.byTooltip('Add'), findsNothing, reason: 'nothing more is written into a published version');
  });

  shellTest('a draft an older app wrote as one text goes on with every word, decision and task', (t) async {
    final (sync, s, _, _) = open();
    final long = List.generate(900, (i) => 'word$i').join(' ');
    _draft(sync, idOf(301), D.coming, body: 'We met.\n$long', decisions: 'Order chemicals\nBuy goggles');
    insertRow(sync.db, 'dept_tasks', {'id': idOf(330), 'meeting': D.coming, 'minutes': idOf(301), 'what': 'Get quotes', 'who': D.member, 'created': 1, 'updated': 1});
    await pumpThemed(t, s, MeetingPage(id: _coming));
    await t.tap(find.text('Go on with the draft').first);
    await t.pumpAndSettle();
    final got = entriesOf(s.db, hexOf(idOf(301)));
    expect(got.where((e) => e.kind == 0).map((e) => e.said).join(' ').split(RegExp(r'\s+')), 'We met. $long'.split(' '), reason: 'no word is missing');
    expect(got.every((e) => e.said.length <= maxEntryText), isTrue);
    expect(got.where((e) => e.kind == 1).map((e) => e.said), ['Order chemicals', 'Buy goggles']);
    expect(got.where((e) => e.kind == 2).single.id, hexOf(idOf(330)), reason: 'the task is the same task');
    expect(_waiting(sync).single.entries.length, got.length);
  });

  test('a long text is cut at the end of lines and words, never inside a character', () {
    expect(piecesOf('  short '), ['short']);
    expect(piecesOf(''), isEmpty);
    final faces = '\u{1F600}' * 3001;
    final p = piecesOf(faces);
    expect(p.join(), faces);
    for (final x in p) {
      expect(x.length, lessThanOrEqualTo(maxEntryText));
      expect(x.runes.every((r) => r == 0x1F600), isTrue);
    }
  });

  shellTest('changing the words of an entry keeps the name of someone who is no longer invited', (t) async {
    final (sync, s, _, _) = open();
    sync.db.execute('DELETE FROM dept_invites WHERE meeting = ? AND user = ?', [D.held, D.head]);
    await pumpThemed(t, s, MinutesPage(meeting: hexOf(D.held), draft: hexOf(D.v2)));
    await t.tap(find.text('A draft entry of the next version.'));
    await t.pumpAndSettle();
    await t.tap(find.text('Change').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Save').last);
    await t.pumpAndSettle();
    expect(entriesOf(s.db, hexOf(D.v2)).single.person, hexOf(D.head));
  });

  shellTest('what Finance kept goes when a right ends or another person signs in, and stays when nothing changed', (t) async {
    final (sync, _, _, _) = open();
    int left() => sync.db.count('SELECT count(*) FROM books_kept');
    void keep() {
      sync.db.execute('CREATE TABLE IF NOT EXISTS books_kept (k TEXT PRIMARY KEY, body TEXT NOT NULL, at INTEGER NOT NULL)');
      sync.db.execute("INSERT OR REPLACE INTO books_kept VALUES ('trial', '{}', 1)");
    }
    void ready(List<int> me, List<int> actions) => sync.handleFrame(_frame(Down.ready, pb.Ready(user: me, token: 't', can: [for (final a in actions) pb.Grant(resource: Int64(221), action: Int64(a), scope: Int64(0))]).writeToBuffer()));
    ready(bytesOf(myHex), [0, 1]);
    keep();
    ready(bytesOf(myHex), [0, 1]);
    expect(left(), 1);
    ready(bytesOf(myHex), [0]);
    expect(left(), 0, reason: 'a right ended');
    keep();
    ready(D.member, [0]);
    expect(left(), 0, reason: 'another person');
  });
}
