// Eduxal: the app for everyone who belongs to a school (owners, staff, guardians), on phones and
// desktops. Offline-first: each school's share lives on the device and syncs with the school.

import 'ui/network.dart';
import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart';
import 'package:fvp/fvp.dart' as fvp;

import 'api.dart';
import 'app.dart';
import 'data/demo.dart';
import 'data/schema.dart';
import 'env.dart';
import 'online/times.dart' show loadZone;
import 'session.dart';
import 'ui/device_notify.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Lesson videos on Windows and Linux play through fvp (its player library ships inside the app);
  // Android, iOS and macOS keep the official video_player. Must never stop the app from starting.
  try {
    fvp.registerWith(
      options: {
        'platforms': ['windows', 'linux'],
      },
    );
  } catch (_) {}
  await loadContract();
  final tokens = await TokenStore.open('eduxal.app.tokens');
  api = SchoolApi(ApiClient(base: apiBase.replaceAll(RegExp(r'/+$'), ''), tokens: tokens));
  session = await Session.open(tokens);
  if (demoMode) await Demo.install(session);
  await loadZone();
  runApp(const EduxalApp());
  // after runApp: nothing that can fail may run before the first frame
  unawaited(DeviceNotify.init());
  NetWatch.start();
}
