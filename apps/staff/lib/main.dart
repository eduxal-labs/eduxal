// Console (Eduxal Console): the staff dashboard (app.eduxal.com) as a desktop and mobile app.
// API base can be changed at build time: --dart-define=API=https://...

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'app.dart';
import 'session.dart';

const apiBase = String.fromEnvironment('API', defaultValue: 'https://api.eduxal.com');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await useDeviceLocale();
  final tokens = await TokenStore.open('eduxal.staff.tokens');
  api = StaffApi(ApiClient(base: apiBase.replaceAll(RegExp(r'/+$'), ''), tokens: tokens));
  session = Session(tokens);
  runApp(const StaffApp());
}
