// The lesson player: controls, keys, words, thumbnail, and the old behaviours (fallback, pausing in the
// background, full screen), with a fake player. Every layout is also tried on a 320 px phone with large text.
import 'package:eduxal_core/content.dart';
import 'package:eduxal_core/eduxal_core.dart' show eduxalTheme;
import 'package:eduxal_core/testing.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

const _id = 'a1b2c3d4e5f6a1b2c3d4e5f6';

Future<Uint8List?> _load(String l, String m) async => Uint8List(4);

Future<void> _host(WidgetTester t, Widget child, {double w = 800, double h = 700, double text = 1}) async {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      theme: eduxalTheme(),
      builder: (c, ch) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)), child: ch!),
      home: Scaffold(body: child),
    ),
  );
}

/// Taps Play and lets the player start.
Future<void> _start(WidgetTester t) async {
  await t.tap(find.byTooltip('Play'));
  await t.pump();
  await t.pump(const Duration(milliseconds: 50));
}

/// Takes the page down so no timer is left behind.
Future<void> _end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
}

Media _video({List<ScriptLine> script = const [], String? silent, int? seconds = 83, String? alt}) =>
    Media(_id, 'video', 'video/mp4', width: 1280, height: 720, seconds: seconds, script: script, silent: silent, alt: alt);

LessonPlayer _player(FakePlayer p, {Media? video, String? title, PlayerOpener? open}) => LessonPlayer(
  key: const Key('player'),
  load: _load,
  lesson: 'l',
  video: video ?? _video(),
  title: title,
  open: open ?? (m, b, d) async => p,
);

void main() {
  group('Media', () {
    test('script and silent are read, old content has neither', () {
      final m = Media.mapOf({
        'a': {
          'kind': 'video',
          'type': 'video/mp4',
          'silent': _id,
          'script': [
            {'at': 4.5, 'say': 'second'},
            {'at': 0, 'say': 'first'},
          ],
        },
        'b': {'kind': 'video', 'type': 'video/mp4'},
      });
      expect(m['a']!.narrated, true);
      expect(m['a']!.silent, _id);
      expect([for (final l in m['a']!.script) l.say], ['first', 'second']);
      expect(m['a']!.script.first.at, 0);
      expect(m['b']!.narrated, false);
      expect(m['b']!.script, isEmpty);
    });

    test('odd content is tolerated', () {
      final m = Media.mapOf({
        'a': {
          'kind': 'video',
          'silent': 7,
          'script': [
            'text',
            {'at': 'x', 'say': 'no'},
            {'at': -1, 'say': 'no'},
            {'at': 1, 'say': 5},
            {'at': 2, 'say': 'yes'},
          ],
        },
        'b': {'script': 'nope', 'silent': ''},
      });
      expect(m['a']!.silent, isNull);
      expect([for (final l in m['a']!.script) l.say], ['yes']);
      expect(m['b']!.script, isEmpty);
      expect(m['b']!.silent, isNull);
    });

    test('the line being said', () {
      const s = [ScriptLine(0, 'a'), ScriptLine(5, 'b'), ScriptLine(9.5, 'c')];
      expect(lineAt(s, Duration.zero)!.say, 'a');
      expect(lineAt(s, const Duration(seconds: 5))!.say, 'b');
      expect(lineAt(s, const Duration(seconds: 9)), isA<ScriptLine>().having((l) => l.say, 'say', 'b'));
      expect(lineAt(s, const Duration(minutes: 3))!.say, 'c');
      expect(lineAt(const [ScriptLine(2, 'x')], Duration.zero), isNull);
    });
  });

  group('thumbnail', () {
    testWidgets('without a poster it is a designed tile with the title, play button and length', (t) async {
      await _host(t, _player(FakePlayer(), title: 'Adding fractions'));
      expect(find.text('Adding fractions'), findsOneWidget);
      expect(find.text('1:23'), findsOneWidget);
      expect(find.byTooltip('Play'), findsOneWidget);
      expect(find.text('With voice'), findsNothing);
    });

    testWidgets('the description is the title when none is given, and a narration is marked', (t) async {
      await _host(t, _player(FakePlayer(), video: _video(alt: 'Fractions on a number line', silent: _id)));
      expect(find.text('Fractions on a number line'), findsOneWidget);
      expect(find.text('With voice'), findsOneWidget);
    });

    testWidgets('the lesson title comes before the description', (t) async {
      await _host(t, VideoTitle(title: 'Shear', child: _player(FakePlayer(), video: _video(alt: 'Silent captioned animation'))));
      expect(find.text('Shear'), findsOneWidget);
      expect(find.text('Silent captioned animation'), findsNothing);
    });

    testWidgets('fits a 320 px phone with large text', (t) async {
      await _host(t, _player(FakePlayer(), title: 'A very long lesson video title that goes on and on', video: _video(silent: _id)), w: 320, h: 568, text: 2);
      expect(t.takeException(), isNull);
      expect(t.getSize(find.byTooltip('Play')).width, greaterThanOrEqualTo(44));
    });
  });

  group('playing', () {
    testWidgets('plays, and the old tooltips are kept', (t) async {
      final p = FakePlayer();
      await _host(t, _player(p));
      await _start(t);
      expect(p.calls, contains('play'));
      expect(find.byTooltip('Pause'), findsOneWidget);
      expect(find.byTooltip('Fullscreen'), findsOneWidget);
      await t.tap(find.byTooltip('Pause'));
      await t.pump();
      expect(p.value.isPlaying, false);
      expect(find.byTooltip('Play'), findsOneWidget);
      await _end(t);
      expect(p.disposed, true);
    });

    testWidgets('10 seconds back and forward', (t) async {
      final p = FakePlayer();
      await _host(t, _player(p));
      await _start(t);
      await t.tap(find.byTooltip('Forward 10 seconds'));
      await t.pump();
      expect(p.value.position, const Duration(seconds: 10));
      await t.tap(find.byTooltip('Forward 10 seconds'));
      await t.pump();
      await t.tap(find.byTooltip('Back 10 seconds'));
      await t.pump();
      expect(p.value.position, const Duration(seconds: 10));
      await t.tap(find.byTooltip('Back 10 seconds'));
      await t.tap(find.byTooltip('Back 10 seconds'));
      await t.pump();
      expect(p.value.position, Duration.zero, reason: 'never before the start');
      await _end(t);
    });

    testWidgets('double tap on the right or left side jumps 10 seconds', (t) async {
      final p = FakePlayer()..at(30);
      await _host(t, _player(p));
      await _start(t);
      final r = t.getRect(find.byKey(const Key('picture')));
      Future<void> twice(Offset o) async {
        await t.tapAt(o);
        await t.pump(const Duration(milliseconds: 60));
        await t.tapAt(o);
        await t.pump(const Duration(milliseconds: 400));
      }

      await twice(Offset(r.right - 30, r.top + 20));
      expect(p.value.position, const Duration(seconds: 40));
      expect(find.text('+10 s'), findsOneWidget);
      await twice(Offset(r.left + 30, r.top + 20));
      expect(p.value.position, const Duration(seconds: 30));
      await _end(t);
    });

    testWidgets('speed 0.75, 1, 1.25, 1.5 and 2', (t) async {
      final p = FakePlayer();
      await _host(t, _player(p));
      await _start(t);
      await t.tap(find.byTooltip('Speed'));
      await t.pumpAndSettle();
      for (final s in ['0.75×', '1×', '1.25×', '1.5×', '2×']) {
        expect(find.text(s), findsWidgets);
      }
      await t.tap(find.text('1.5×'));
      await t.pumpAndSettle();
      expect(p.value.playbackSpeed, 1.5);
      expect(find.text('1.5×'), findsOneWidget);
      await _end(t);
    });

    testWidgets('mute and unmute', (t) async {
      final p = FakePlayer();
      await _host(t, _player(p));
      await _start(t);
      await t.tap(find.byTooltip('Mute'));
      await t.pump();
      expect(p.value.volume, 0);
      await t.tap(find.byTooltip('Unmute'));
      await t.pump();
      expect(p.value.volume, 1);
      await _end(t);
    });

    testWidgets('at the end there is a clear Replay', (t) async {
      final p = FakePlayer();
      await _host(t, _player(p));
      await _start(t);
      expect(find.text('Replay'), findsNothing);
      p.set(p.value.copyWith(position: p.value.duration, isPlaying: false));
      await t.pump();
      expect(find.text('Replay'), findsOneWidget);
      await t.tap(find.text('Replay'));
      await t.pump();
      expect(p.value.position, Duration.zero);
      expect(p.value.isPlaying, true);
      expect(find.text('Replay'), findsNothing);
      await _end(t);
    });

    testWidgets('a spinner shows while it buffers', (t) async {
      final p = FakePlayer();
      await _host(t, _player(p));
      await _start(t);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      p.set(p.value.copyWith(isBuffering: true));
      await t.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      p.set(p.value.copyWith(isBuffering: false));
      await t.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await _end(t);
    });

    testWidgets('the progress bar can be dragged and shows the time', (t) async {
      final p = FakePlayer();
      await _host(t, _player(p));
      await _start(t);
      final bar = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_Bar');
      final r = t.getRect(bar);
      expect(r.height, greaterThanOrEqualTo(44));
      final g = await t.startGesture(Offset(r.left + 8, r.center.dy));
      await g.moveBy(Offset((r.width - 16) / 2, 0));
      await t.pump();
      expect(find.textContaining('0:3'), findsOneWidget, reason: 'the time under the finger');
      await g.up();
      await t.pump();
      expect(p.value.position.inSeconds, inInclusiveRange(25, 35));
      await t.tapAt(Offset(r.left + 8, r.center.dy));
      await t.pump();
      expect(p.value.position.inSeconds, lessThan(3));
      await _end(t);
    });

    testWidgets('words on and off follow the script', (t) async {
      final p = FakePlayer();
      const script = [ScriptLine(0, 'Hello class'), ScriptLine(10, 'Now fractions')];
      await _host(t, _player(p, video: _video(script: script, silent: _id)));
      await _start(t);
      expect(find.text('Hello class'), findsNothing);
      await t.tap(find.byTooltip('Show words'));
      await t.pump();
      expect(find.text('Hello class'), findsOneWidget);
      p.at(12);
      await t.pump();
      expect(find.text('Now fractions'), findsOneWidget);
      await t.tap(find.byTooltip('Hide words'));
      await t.pump();
      expect(find.text('Now fractions'), findsNothing);
      await _end(t);
    });

    testWidgets('no words button when the video has no script', (t) async {
      final p = FakePlayer();
      await _host(t, _player(p));
      await _start(t);
      expect(find.byTooltip('Show words'), findsNothing);
      await _end(t);
    });

    testWidgets('controls hide while playing and tap brings them back', (t) async {
      final p = FakePlayer();
      await _host(t, _player(p));
      await _start(t);
      await t.pump(const Duration(seconds: 4));
      final fades = find.descendant(of: find.byKey(const Key('player')), matching: find.byType(AnimatedOpacity));
      expect(t.widget<AnimatedOpacity>(fades.first).opacity, 0);
      await t.tapAt(t.getRect(find.byKey(const Key('picture'))).center);
      await t.pump(const Duration(milliseconds: 400));
      expect(t.widget<AnimatedOpacity>(fades.first).opacity, 1);
      await _end(t);
    });

    testWidgets('pauses when the app goes to the background', (t) async {
      final p = FakePlayer();
      await _host(t, _player(p));
      await _start(t);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      expect(p.value.isPlaying, false);
      await _end(t);
    });

    testWidgets('full screen opens and closes', (t) async {
      final p = FakePlayer();
      await _host(t, _player(p));
      await _start(t);
      await t.tap(find.byTooltip('Fullscreen'));
      await t.pumpAndSettle();
      expect(find.byTooltip('Close'), findsOneWidget);
      expect(find.byTooltip('Exit'), findsOneWidget);
      await t.tap(find.byTooltip('Close'));
      await t.pumpAndSettle();
      expect(find.byTooltip('Close'), findsNothing);
      await _end(t);
    });

    testWidgets('a video the device cannot play says so, never a dead box', (t) async {
      await _host(t, _player(FakePlayer(), open: (m, b, d) async => throw const PlayerFailed(null)));
      await _start(t);
      expect(find.text("This device can't play the video."), findsOneWidget);
      expect(find.byTooltip('Play'), findsOneWidget);
    });

    testWidgets('a video that is not on the device and offline says so', (t) async {
      await _host(
        t,
        LessonPlayer(load: (l, m) async => null, lesson: 'l', video: _video(), open: (m, b, d) async => FakePlayer()),
      );
      await _start(t);
      expect(find.text('The video needs the internet the first time.'), findsOneWidget);
    });
  });

  group('keyboard', () {
    testWidgets('space, left, right, m and f', (t) async {
      final p = FakePlayer();
      await _host(t, _player(p));
      await _start(t);
      await t.sendKeyEvent(LogicalKeyboardKey.space);
      await t.pump();
      expect(p.value.isPlaying, false);
      await t.sendKeyEvent(LogicalKeyboardKey.space);
      await t.pump();
      expect(p.value.isPlaying, true);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.pump();
      expect(p.value.position, const Duration(seconds: 10));
      await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await t.pump();
      expect(p.value.position, Duration.zero);
      await t.sendKeyEvent(LogicalKeyboardKey.keyM);
      await t.pump();
      expect(p.value.volume, 0);
      await t.sendKeyEvent(LogicalKeyboardKey.keyF);
      await t.pumpAndSettle();
      expect(find.byTooltip('Close'), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.keyF);
      await t.pumpAndSettle();
      expect(find.byTooltip('Close'), findsNothing);
      await _end(t);
    });

    testWidgets('keys never go to the player while someone types', (t) async {
      final p = FakePlayer();
      final field = TextEditingController();
      await _host(
        t,
        Column(
          children: [
            TextField(controller: field, autofocus: true),
            Expanded(child: _player(p)),
          ],
        ),
      );
      await _start(t);
      await t.tap(find.byType(TextField));
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.keyM);
      await t.sendKeyEvent(LogicalKeyboardKey.space);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.pump();
      expect(p.value.volume, 1, reason: 'm did not mute');
      expect(p.value.isPlaying, true, reason: 'space did not pause');
      expect(p.value.position, Duration.zero, reason: 'right did not jump');
      await t.enterText(find.byType(TextField), 'mm');
      expect(field.text, 'mm');
      await _end(t);
    });
  });

  group('small phones', () {
    for (final (name, w, h, text) in [('320 px', 320.0, 568.0, 1.0), ('320 px, large text', 320.0, 568.0, 2.0), ('360 px, 1.5 text', 360.0, 640.0, 1.5)]) {
      testWidgets('controls fit and are at least 44 px: $name', (t) async {
        final p = FakePlayer(duration: const Duration(hours: 1, minutes: 30));
        await _host(t, _player(p, video: _video(script: const [ScriptLine(0, 'A long line of words that has to wrap onto more than one line on a small phone')], silent: _id)), w: w, h: h, text: text);
        await _start(t);
        await t.tap(find.byTooltip('Show words'));
        p.set(p.value.copyWith(isBuffering: true, position: const Duration(minutes: 61, seconds: 5)));
        await t.pump();
        expect(t.takeException(), isNull);
        for (final tip in ['Back 10 seconds', 'Forward 10 seconds', 'Pause', 'Speed', 'Mute', 'Hide words', 'Fullscreen']) {
          final s = t.getSize(find.byTooltip(tip));
          expect(s.width, greaterThanOrEqualTo(44), reason: tip);
          expect(s.height, greaterThanOrEqualTo(44), reason: tip);
        }
        final screen = t.getRect(find.byKey(const Key('picture')));
        for (final tip in ['Back 10 seconds', 'Forward 10 seconds', 'Speed', 'Mute', 'Hide words', 'Fullscreen']) {
          final r = t.getRect(find.byTooltip(tip));
          expect(r.left, greaterThanOrEqualTo(screen.left - 0.5), reason: tip);
          expect(r.right, lessThanOrEqualTo(screen.right + 0.5), reason: tip);
        }
        p.set(p.value.copyWith(isBuffering: false, isPlaying: false, position: p.value.duration));
        await t.pump();
        expect(find.text('Replay'), findsOneWidget);
        expect(t.takeException(), isNull);
        await _end(t);
      });
    }
  });
}
