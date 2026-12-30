// Record voice: the page with a fake microphone, fake player and fake server; the lesson swap; the
// "Record voice" button under a lesson video. Also on a 320 px phone with large text.
import 'dart:async';
import 'dart:typed_data';

import 'package:eduxal_core/content.dart' as cx;
import 'package:eduxal_core/eduxal_core.dart';
import 'package:eduxal_core/testing.dart';
import 'package:eduxal_staff/pages/content_doc.dart';
import 'package:eduxal_staff/pages/content_widgets.dart';
import 'package:eduxal_staff/pages/voice.dart';
import 'package:eduxal_staff/voice/mic.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

const _video = 'a1b2c3d4e5f6a1b2c3d4e5f6';
const _silent = 'b1b2c3d4e5f6a1b2c3d4e5f6';
const _joined = 'c1b2c3d4e5f6a1b2c3d4e5f6';

class FakeMic implements VoiceMic {
  bool isSupported = true;
  MicProblem? refuse; // thrown by prepare
  MicProblem? failStart;
  int starts = 0, stops = 0, cancels = 0;
  bool disposed = false;
  final _level = StreamController<double>.broadcast();
  void loud(double v) => _level.add(v);

  @override
  Future<bool> supported() async => isSupported;
  @override
  Future<void> prepare() async {
    if (refuse != null) throw MicException(refuse!);
  }

  @override
  Future<void> start() async {
    if (failStart != null) throw MicException(failStart!);
    starts++;
  }

  @override
  Stream<double> get level => _level.stream;
  @override
  Future<Uint8List> stop() async {
    stops++;
    return Uint8List.fromList([stops, 2, 3]);
  }

  @override
  Future<void> cancel() async => cancels++;
  @override
  Future<void> dispose() async => disposed = true;
}

class FakeVoiceApi implements VoiceApi {
  FakeVoiceApi({this.script, this.silent = _silent});
  final List<Json>? script;
  final String silent;
  Object? joinError;
  final joins = <({List<Json> script, List<Uint8List> clips})>[];

  @override
  Future<Json> info(String lesson, String media) async => {'silent': silent, 'script': script};
  @override
  Future<Uint8List> bytes(String lesson, String media) async => Uint8List(8);
  @override
  Future<Json> join(String lesson, String media, List<Json> script, List<Uint8List> clips) async {
    if (joinError != null) throw joinError!;
    joins.add((script: script, clips: clips));
    return {
      'id': _joined,
      'kind': 'video',
      'type': 'video/mp4',
      'size': 1000,
      'width': 1280,
      'height': 720,
      'seconds': 31,
      'silent': silent,
      'script': [
        for (final (i, l) in script.indexed) {'at': i * 10.5, 'say': l['say']},
      ],
      'starts': [for (var i = 0; i < script.length; i++) i * 10.0],
    };
  }
}

final List<Json> _three = [
  {'at': 0, 'say': 'Welcome to fractions.'},
  {'at': 10, 'say': 'A half is one of two parts.'},
  {'at': 20, 'say': 'Now you try.'},
];

class Rig {
  Rig({FakeVoiceApi? api, this.canSubmit = false, this.words = const []}) : api = api ?? FakeVoiceApi(script: _three);
  final FakeVoiceApi api;
  final List<cx.ScriptLine> words;
  final mic = FakeMic();
  final players = <FakePlayer>[];
  final opened = <String>[];
  final saved = <(Json, bool)>[];
  final bool canSubmit;
  Object? saveError;

  FakePlayer get video => players.first;

  Widget page() => VoicePage(
    lesson: 'l',
    media: _video,
    title: 'Fractions',
    canSubmit: canSubmit,
    words: words,
    api: api,
    mic: () => mic,
    open: (m, b, d) async {
      opened.add(m.id);
      final p = FakePlayer(duration: const Duration(seconds: 30));
      players.add(p);
      return p;
    },
    onSave: (j, submit) async {
      if (saveError != null) throw saveError!;
      saved.add((j, submit));
    },
  );
}

Future<void> _show(WidgetTester t, Rig rig, {double w = 400, double h = 2000, double text = 1, bool viaRoute = false}) async {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      theme: eduxalTheme(),
      builder: (c, ch) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)), child: ch!),
      home: viaRoute
          ? Builder(
              builder: (c) => Scaffold(
                body: Center(
                  child: FilledButton(onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => rig.page())), child: const Text('Open')),
                ),
              ),
            )
          : rig.page(),
    ),
  );
  if (viaRoute) {
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
  }
  await t.pump();
  await t.pump(const Duration(milliseconds: 50));
}

Future<void> _tick(WidgetTester t, int ms) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// Presses the first Record (or Record again) button and runs the 3-2-1.
Future<void> _startTake(WidgetTester t) async {
  await t.ensureVisible(find.text('Record').first);
  await t.tap(find.text('Record').first);
  await t.pump();
  await _tick(t, 3000);
  await t.pump(const Duration(milliseconds: 50));
}

Future<void> _record(WidgetTester t, {int ms = 1500}) async {
  await _startTake(t);
  await _tick(t, ms);
  await t.ensureVisible(find.text('Stop'));
  await t.tap(find.text('Stop'));
  await t.pump();
  await t.pump(const Duration(milliseconds: 50));
}

Future<void> _recordAll(WidgetTester t, int n) async {
  for (var i = 0; i < n; i++) {
    await _record(t);
  }
}

Future<void> _join(WidgetTester t) async {
  await t.ensureVisible(find.text('Join voice and video'));
  await t.tap(find.text('Join voice and video'));
  await t.pump();
  await t.pump(const Duration(milliseconds: 50));
}

/// Takes the page down so no timer is left behind.
Future<void> _end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
}

VoidCallback? _pressed(WidgetTester t, Finder label) => t.widget<FilledButton>(find.ancestor(of: label, matching: find.bySubtype<FilledButton>()).first).onPressed;

void main() {
  testWidgets('shows the silent video and one card per script line', (t) async {
    final rig = Rig();
    await _show(t, rig);
    expect(rig.opened, [_silent], reason: 'the original silent video is the one shown');
    expect(rig.video.calls, contains('volume 0.0'));
    expect(find.text('0 of 3 recorded'), findsOneWidget);
    expect(find.text('Record'), findsNWidgets(3));
    expect(find.text('Welcome to fractions.'), findsOneWidget);
    expect(find.textContaining('starts 0:10.0'), findsOneWidget);
    expect(find.text('Join voice and video'), findsOneWidget);
    expect(_pressed(t, find.text('Join voice and video')), isNull);
    await _end(t);
    expect(rig.mic.disposed, true);
    expect(rig.video.disposed, true);
  });

  testWidgets('a line: 3-2-1, meter, timer, the picture plays muted, then Listen and Record again', (t) async {
    final rig = Rig();
    await _show(t, rig);
    await t.tap(find.text('Record').first);
    await t.pump();
    expect(find.text('3'), findsOneWidget);
    expect(rig.mic.starts, 0, reason: 'not before the countdown ends');
    await t.pump(const Duration(seconds: 1));
    expect(find.text('2'), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
    expect(find.text('1'), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(milliseconds: 50));
    expect(rig.mic.starts, 1);
    expect(find.text('Stop'), findsOneWidget);
    expect(rig.video.calls, containsAllInOrder(['seek 0.0', 'play']));
    expect(rig.video.value.volume, 0);
    // the level meter follows the microphone (the last bar on the page; the first is the progress)
    rig.mic.loud(0.5);
    await t.pump(const Duration(milliseconds: 100));
    expect(t.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator).last).value, 0.5);
    await _tick(t, 2000);
    expect(find.textContaining('0:02'), findsWidgets, reason: 'the timer runs');
    // the other lines cannot start meanwhile
    expect(find.text('Record'), findsNWidgets(2));
    expect(_pressed(t, find.text('Record').first), isNull);
    await t.tap(find.text('Stop'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(rig.mic.stops, 1);
    expect(rig.video.value.isPlaying, false);
    expect(find.text('1 of 3 recorded'), findsOneWidget);
    expect(find.text('Record again'), findsOneWidget);
    expect(find.text('Listen'), findsOneWidget);
    await _end(t);
  });

  testWidgets("the video only plays that line's part", (t) async {
    final rig = Rig();
    await _show(t, rig);
    await _startTake(t); // line 1 is 0 to 10 s
    expect(rig.video.value.isPlaying, true);
    rig.video.at(10.2);
    await t.pump();
    expect(rig.video.value.isPlaying, false, reason: 'stopped where the next line starts');
    expect(find.text('Stop'), findsOneWidget, reason: 'the voice may go on');
    await t.tap(find.text('Stop'));
    await t.pump();
    await _end(t);
  });

  testWidgets('a take that is too short is refused', (t) async {
    final rig = Rig();
    await _show(t, rig);
    await _startTake(t);
    await t.tap(find.text('Stop'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(find.textContaining('too short'), findsOneWidget);
    expect(find.text('0 of 3 recorded'), findsOneWidget);
    await _end(t);
  });

  testWidgets('the countdown can be cancelled', (t) async {
    final rig = Rig();
    await _show(t, rig);
    await t.tap(find.text('Record').first);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Cancel'));
    await t.pump();
    await t.pump(const Duration(seconds: 5));
    expect(rig.mic.starts, 0);
    expect(find.text('Record'), findsNWidgets(3));
    await _end(t);
  });

  testWidgets('Listen plays the take with the picture, and it ends by itself', (t) async {
    final rig = Rig();
    await _show(t, rig);
    await _record(t);
    await t.tap(find.text('Listen'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(rig.opened.length, 2, reason: 'the take opened for listening');
    final audio = rig.players.last;
    expect(audio.value.isPlaying, true);
    expect(rig.video.value.isPlaying, true);
    expect(find.text('Stop listening'), findsOneWidget);
    audio.set(audio.value.copyWith(position: audio.value.duration, isPlaying: false));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(find.text('Listen'), findsOneWidget);
    expect(rig.video.value.isPlaying, false);
    expect(audio.disposed, true);
    await _end(t);
  });

  testWidgets('record all, join, preview, save to lesson', (t) async {
    final rig = Rig();
    await _show(t, rig, viaRoute: true);
    await _recordAll(t, 3);
    expect(find.text('3 of 3 recorded'), findsOneWidget);
    await _join(t);
    final call = rig.api.joins.single;
    expect([for (final l in call.script) l['say']], ['Welcome to fractions.', 'A half is one of two parts.', 'Now you try.']);
    expect([for (final l in call.script) l['at']], [0, 10, 20]);
    expect(call.clips.length, 3);
    expect(call.clips.map((c) => c.first).toSet().length, 3, reason: 'one different take per line');
    expect(find.text('Listen to the result'), findsOneWidget);
    expect(find.byTooltip('Play'), findsOneWidget, reason: 'the result opens in the player');
    expect(find.text('With voice'), findsOneWidget);
    expect(find.text('Save and send for review'), findsNothing);
    await t.ensureVisible(find.text('Save to lesson'));
    await t.tap(find.text('Save to lesson'));
    await t.pumpAndSettle();
    expect(rig.saved.single.$2, false);
    expect(rig.saved.single.$1['id'], _joined);
    expect(find.text('Open'), findsOneWidget, reason: 'the page closed');
  });

  testWidgets('edited words are what is sent, and a save error stays on the page', (t) async {
    final rig = Rig(canSubmit: true);
    await _show(t, rig, viaRoute: true);
    await t.enterText(find.widgetWithText(TextField, 'Welcome to fractions.'), 'Hello everyone.');
    await _recordAll(t, 3);
    await _join(t);
    expect(rig.api.joins.single.script.first['say'], 'Hello everyone.');
    rig.saveError = ApiError(400, 'invalid_content', 'title is empty');
    await t.ensureVisible(find.text('Save and send for review'));
    await t.tap(find.text('Save and send for review'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(find.textContaining('Not saved'), findsOneWidget);
    expect(rig.saved, isEmpty);
    rig.saveError = null;
    await t.tap(find.text('Save and send for review'));
    await t.pumpAndSettle();
    expect(rig.saved.single.$2, true);
    expect(find.text('Open'), findsOneWidget);
  });

  testWidgets('changing a line after joining asks to join again', (t) async {
    final rig = Rig();
    await _show(t, rig);
    await _recordAll(t, 3);
    await _join(t);
    expect(find.text('Save to lesson'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextField, 'Now you try.'), 'Now you try it.');
    await t.pump();
    expect(find.text('Save to lesson'), findsNothing);
    expect(find.text('Join voice and video'), findsOneWidget);
    await _end(t);
  });

  testWidgets('a line without words cannot be joined', (t) async {
    final rig = Rig();
    await _show(t, rig);
    await _recordAll(t, 3);
    await t.enterText(find.widgetWithText(TextField, 'A half is one of two parts.'), '  ');
    await t.tap(find.text('Join voice and video'));
    await t.pump();
    expect(find.text('Line 2 has no words.'), findsOneWidget);
    expect(rig.api.joins, isEmpty);
    await _end(t);
  });

  testWidgets("the server's refusals are said in plain words", (t) async {
    final rig = Rig()..api.joinError = ApiError(400, 'mixed_clips', 'x');
    await _show(t, rig);
    await _recordAll(t, 3);
    await _join(t);
    expect(find.textContaining('do not match'), findsOneWidget);
    rig.api.joinError = ApiError(400, 'not_h264_mp4', 'x');
    await _join(t);
    expect(find.textContaining('H.264'), findsOneWidget);
    await _end(t);
  });

  group('the microphone', () {
    testWidgets('refused: says how to allow it, and works once allowed', (t) async {
      final rig = Rig();
      rig.mic.refuse = MicProblem.denied;
      await _show(t, rig);
      await t.tap(find.text('Record').first);
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      expect(find.textContaining('microphone is blocked'), findsOneWidget);
      expect(rig.mic.starts, 0);
      expect(find.text('Record'), findsNWidgets(3));
      rig.mic.refuse = null;
      await _record(t);
      expect(find.textContaining('microphone is blocked'), findsNothing);
      expect(find.text('1 of 3 recorded'), findsOneWidget);
      await _end(t);
    });

    testWidgets('missing', (t) async {
      final rig = Rig();
      rig.mic.refuse = MicProblem.missing;
      await _show(t, rig);
      await t.tap(find.text('Record').first);
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      expect(find.textContaining('No microphone was found'), findsOneWidget);
      await _end(t);
    });

    testWidgets('cannot be started', (t) async {
      final rig = Rig();
      rig.mic.failStart = MicProblem.missing;
      await _show(t, rig);
      await _startTake(t);
      expect(find.textContaining('No microphone was found'), findsOneWidget);
      expect(find.text('Record'), findsNWidgets(3));
      await _end(t);
    });

    testWidgets('a browser that cannot record AAC in MP4 says which to use', (t) async {
      final rig = Rig();
      rig.mic.isSupported = false;
      await _show(t, rig);
      expect(find.textContaining('Use Chrome or Edge, or the Eduxal Console app.'), findsOneWidget);
      expect(_pressed(t, find.text('Record').first), isNull);
      await _end(t);
    });
  });

  group('a video without a script', () {
    testWidgets('words prepared in the lesson fill the lines; those of a narrated video do not', (t) async {
      const words = [cx.ScriptLine(0, 'Look at the square.'), cx.ScriptLine(5.8, 'Now we shear it.')];
      await _show(t, Rig(api: FakeVoiceApi(silent: _video), words: words));
      expect(find.text('0 of 2 recorded'), findsOneWidget);
      expect(find.text('Look at the square.'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await _show(t, Rig(api: FakeVoiceApi(), words: words));
      expect(find.text('0 of 1 recorded'), findsOneWidget);
    });

    testWidgets('one empty line; lines are added and set from the video position', (t) async {
      final rig = Rig(api: FakeVoiceApi());
      await _show(t, rig);
      expect(find.text('0 of 1 recorded'), findsOneWidget);
      expect(find.textContaining('no words yet'), findsOneWidget);
      // at 0:00 there is already a line
      await t.tap(find.text('Add a line at the video position'));
      await t.pump();
      expect(find.textContaining('Play the video to where the new part begins'), findsOneWidget);
      rig.video.at(12.34);
      await t.pump();
      await t.tap(find.text('Add a line at the video position'));
      await t.pump();
      expect(find.text('0 of 2 recorded'), findsOneWidget);
      expect(find.textContaining('starts 0:12.3'), findsOneWidget);
      // move it
      rig.video.at(15);
      await t.pump();
      await t.tap(find.byTooltip('Set start to the video position'));
      await t.pump();
      expect(find.textContaining('starts 0:15.0'), findsOneWidget);
      // before the line before is refused
      rig.video.at(0.05);
      await t.pump();
      await t.tap(find.byTooltip('Set start to the video position'));
      await t.pump();
      expect(find.textContaining('must start after the line before'), findsOneWidget);
      // remove it again; the last one stays
      await t.tap(find.byTooltip('Remove line').last);
      await t.pump();
      expect(find.text('0 of 1 recorded'), findsOneWidget);
      await t.tap(find.byTooltip('Remove line'));
      await t.pump();
      expect(find.text('A video needs at least one line.'), findsOneWidget);
      await _end(t);
    });

    testWidgets('an already narrated video starts from its silent original', (t) async {
      final rig = Rig();
      await _show(t, rig);
      expect(rig.opened.single, _silent);
      await _end(t);
    });
  });

  group('leaving', () {
    testWidgets('with recordings asks first; Keep stays, Leave goes', (t) async {
      final rig = Rig();
      await _show(t, rig, viaRoute: true);
      await _record(t);
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      expect(find.text('Leave without saving?'), findsOneWidget);
      await t.tap(find.text('Keep recording'));
      await t.pumpAndSettle();
      expect(find.text('Record voice'), findsOneWidget);
      expect(find.text('1 of 3 recorded'), findsOneWidget);
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      await t.tap(find.text('Leave'));
      await t.pumpAndSettle();
      expect(find.text('Open'), findsOneWidget);
      expect(rig.mic.disposed, true);
    });

    testWidgets('with nothing recorded it just closes', (t) async {
      final rig = Rig();
      await _show(t, rig, viaRoute: true);
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      expect(find.text('Leave without saving?'), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });
  });

  group('small phones', () {
    for (final (name, text, h) in [('320 px', 1.0, 2000.0), ('320 px, large text', 2.0, 3200.0)]) {
      testWidgets('nothing overflows and buttons are big enough: $name', (t) async {
        final rig = Rig();
        await _show(t, rig, w: 320, h: h, text: text);
        expect(t.takeException(), isNull);
        final record = find.ancestor(of: find.text('Record').first, matching: find.bySubtype<FilledButton>()).first;
        expect(t.getSize(record).height, greaterThanOrEqualTo(56));
        for (final tip in ['Play the video', 'Remove line']) {
          expect(t.getSize(find.byTooltip(tip).first).width, greaterThanOrEqualTo(44), reason: tip);
          expect(t.getSize(find.byTooltip(tip).first).height, greaterThanOrEqualTo(44), reason: tip);
        }
        // recording, listening and the finish all fit too
        await _startTake(t);
        expect(find.text('Stop'), findsOneWidget);
        rig.mic.loud(0.9);
        await _tick(t, 1500);
        expect(t.takeException(), isNull);
        await t.tap(find.text('Stop'));
        await t.pump();
        await t.pump(const Duration(milliseconds: 50));
        expect(t.takeException(), isNull);
        expect(t.getSize(find.ancestor(of: find.text('Listen'), matching: find.bySubtype<OutlinedButton>()).first).height, greaterThanOrEqualTo(44));
        await _recordAll(t, 2);
        await _join(t);
        expect(find.text('Save to lesson'), findsOneWidget);
        expect(t.takeException(), isNull);
        expect(t.getSize(find.ancestor(of: find.text('Save to lesson'), matching: find.bySubtype<FilledButton>()).first).height, greaterThanOrEqualTo(44));
        await _end(t);
      });
    }
  });

  group('the lesson', () {
    LessonDoc base() => LessonDoc(
      title: 'Fractions',
      objectives: const [],
      blocks: [
        ContentBlock('text', text: 'Hello'),
        ContentBlock('video', media: _video, caption: 'Watch'),
      ],
      media: {
        _video: {
          'kind': 'video',
          'type': 'video/mp4',
          'size': 5,
          'width': 640,
          'height': 360,
          'seconds': 30,
          'alt': 'A video',
          'poster': 'p',
          'source': {'url': 'https://example.com/v'},
        },
        'p': {'kind': 'image', 'type': 'image/png', 'size': 3},
      },
    );

    Json joinedJson(String id, String say, int seconds) => {
      'id': id,
      'kind': 'video',
      'type': 'video/mp4',
      'size': 1000,
      'width': 1280,
      'height': 720,
      'seconds': seconds,
      'silent': _silent,
      'script': [
        {'at': 0, 'say': say},
        {'at': 10.5, 'say': 'b'},
      ],
    };

    test('the video block and media entry are swapped for the joined video', () {
      final doc = withVoice(base(), _video, joinedJson(_joined, 'a', 31));
      expect(doc.blocks[1].media, _joined);
      expect(doc.blocks[1].caption, 'Watch');
      expect(doc.blocks[0].text, 'Hello');
      final out = writeLesson(doc);
      final media = out['media'] as Map;
      expect(media.containsKey(_video), false, reason: 'the old video is no longer used');
      expect(media.containsKey('p'), true, reason: 'its cover stays');
      final m = media[_joined] as Map;
      expect(m['silent'], _silent);
      expect(m['seconds'], 31);
      expect(m['size'], 1000);
      expect(m['width'], 1280);
      expect(m['alt'], 'A video');
      expect(m['poster'], 'p');
      expect((m['script'] as List).length, 2);
      // and the player reads it back
      final back = cx.Lesson.of(out).media[_joined]!;
      expect(back.narrated, true);
      expect(back.script.last.at, 10.5);
      expect(back.poster, 'p');
      expect(lessonProblem(doc), isNull);
    });

    test('re-recording a narrated video keeps the silent original and replaces the script', () {
      const next = 'd1b2c3d4e5f6a1b2c3d4e5f6';
      final first = withVoice(base(), _video, joinedJson(_joined, 'old', 31));
      final again = withVoice(first, _joined, joinedJson(next, 'new', 33));
      final media = writeLesson(again)['media'] as Map;
      expect(media.keys.toSet(), {next, 'p'});
      expect(((media[next] as Map)['script'] as List).first['say'], 'new');
      expect((media[next] as Map)['silent'], _silent);
    });

    testWidgets('"Record voice" sits under a lesson video only where the person may edit', (t) async {
      final taps = <String>[];
      Future<void> show(void Function(String)? hook, cx.Media m) => t.pumpWidget(
        MaterialApp(
          theme: eduxalTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: VoiceHooks(
                record: hook,
                child: Builder(builder: (c) => videoTile(c, 'l', m, null)),
              ),
            ),
          ),
        ),
      );

      await show(taps.add, cx.Media(_video, 'video', 'video/mp4', seconds: 30));
      expect(find.text('Record voice'), findsOneWidget);
      await t.tap(find.text('Record voice'));
      expect(taps, [_video]);
      await show(taps.add, cx.Media(_joined, 'video', 'video/mp4', seconds: 30, silent: _silent));
      expect(find.text('Record voice again'), findsOneWidget);
      expect(find.text('With voice'), findsOneWidget);
      await show(null, cx.Media(_video, 'video', 'video/mp4', seconds: 30));
      expect(find.text('Record voice'), findsNothing);
      await t.pumpWidget(const SizedBox());
    });
  });

  group('messages', () {
    test('each microphone problem is said plainly', () {
      expect(micMessage(MicProblem.unsupported), contains('Use Chrome or Edge, or the Eduxal Console app.'));
      expect(micMessage(MicProblem.denied), contains('blocked'));
      expect(micMessage(MicProblem.missing), contains('No microphone'));
    });

    test("the server's words for a bad join", () {
      expect(errorText(ApiError(400, 'not_h264_mp4', '')), contains('H.264'));
      expect(errorText(ApiError(400, 'bad_clip', '', data: {'line': 2})), contains('line 3'));
      expect(errorText(ApiError(400, 'bad_clip', '')), isNot(contains('line')));
      expect(errorText(ApiError(400, 'mixed_clips', '')), contains('do not match'));
      expect(errorText(ApiError(413, 'too_large', '')), contains('too big'));
    });
  });
}
