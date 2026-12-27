// Console (Eduxal Console): the staff dashboard (app.eduxal.com) as a desktop and mobile app.
// API base can be changed at build time: --dart-define=API=https://...

import 'package:eduxal_core/eduxal_core.dart';
import 'package:fvp/fvp.dart' as fvp;
import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'app.dart';
import 'offline/offline.dart';
import 'session.dart';

const apiBase = String.fromEnvironment('API', defaultValue: 'https://api.eduxal.com');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Lesson videos play in place: video_player has no Windows or Linux backend, so fvp (bundled libmdk) serves
  // those. Never let it stop the app from starting (Dec 20 splash rule); the player falls back to the system one.
  try {
    fvp.registerWith(
      options: {
        'platforms': ['windows', 'linux'],
      },
    );
  } catch (_) {}
  await useDeviceLocale();
  final tokens = await TokenStore.open('eduxal.staff.tokens');
  final server = apiBase.replaceAll(RegExp(r'/+$'), '');
  api = StaffApi(ApiClient(base: server, tokens: tokens));
  // Saved answers: opened from this user's file before the first page, so the Console starts offline too.
  offline = Offline(api.c, server)..onForget = api.forget;
  try {
    await ConsoleStore.bind(offline.cache, server: server, user: userOfToken(tokens.value?.access));
  } catch (_) {
    // A damaged file never stops the app: it starts without saved answers.
    await ConsoleStore.wipe(offline.cache, server: server).catchError((_) {});
  }
  session = Session(tokens);
  runApp(const StaffApp());
}
