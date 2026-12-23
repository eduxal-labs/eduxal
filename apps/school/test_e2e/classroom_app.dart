// Opens the live classroom on its own, for trying real sound and pictures between copies of the app
// (test_e2e/README.md). ROOM_URL and ROOM_TOKEN say where; ACT lists what this copy does by itself, in
// order: begin, mic, screen, camera, hand, wait-speak, let:<name>, say:<text>, sleep:<s>, off:<what>, cut (lose the line),
// end. It prints one line of its state every second.

import 'dart:async';
import 'dart:io';

import 'package:eduxal_school/online/classroom_page.dart';
import 'package:eduxal_school/online/live.dart';
import 'package:eduxal_school/ui/kit.dart' show schoolTheme;
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final env = Platform.environment;
  final room = Classroom(url: Uri.parse(env['ROOM_URL']!), token: () async => env['ROOM_TOKEN']!);
  runApp(MaterialApp(debugShowCheckedModeBanner: false, theme: schoolTheme(), home: ClassroomPage(room: room, title: 'Mathematics', topic: 'Fractions')));
  Timer.periodic(const Duration(seconds: 1), (_) {
    final p = room.pictures.map((p) => '${p.name}:${p.renderer.videoWidth}x${p.renderer.videoHeight}').join(',');
    stdout.writeln('ROOM ${room.state.name} live=${room.live} people=${room.people.length} pictures=[$p] sending=${[for (final n in ['mic', 'camera', 'screen']) if (room.sending(n)) n]} lines=${room.lines.length} why=${room.why}');
  });
  Future<void> until(bool Function() ok) async {
    while (!ok()) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  for (final act in (env['ACT'] ?? '').split(' ').where((a) => a.isNotEmpty)) {
    await until(() => room.state == RoomState.inside);
    final [what, ...rest] = act.split(':');
    final arg = rest.join(':').replaceAll('_', ' ');
    try {
      switch (what) {
        case 'begin' || 'end':
          await room.ask({'do': what});
        case 'mic' || 'camera':
          await room.start(what);
        case 'screen':
          await room.start(what, source: (await desktopCapturer.getSources(types: [SourceType.Screen])).first.id);
        case 'off':
          await room.stop(arg);
        case 'hand':
          await room.ask({'do': 'hand', 'up': true});
        case 'wait-speak':
          await until(() => room.maySpeak);
        case 'let':
          await until(() => room.people.values.any((p) => p.name.startsWith(arg) && p.hand));
          await room.ask({'do': 'speak', 'person': room.people.values.firstWhere((p) => p.name.startsWith(arg)).id, 'on': true});
        case 'say':
          await room.ask({'do': 'say', 'text': arg});
        case 'cut':
          // ignore: invalid_use_of_visible_for_testing_member
          room.cut();
        case 'sleep':
          await Future<void>.delayed(Duration(seconds: int.parse(arg)));
      }
      stdout.writeln('ACT $act done');
    } catch (e, s) {
      stdout.writeln('ACT $act FAILED $e\n$s');
    }
  }
}
