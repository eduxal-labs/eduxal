// The player of a recorded lesson alone, on a recording served somewhere (see README.md):
//   flutter run -d linux -t test_e2e/watch_app.dart --dart-define=TAPE=http://localhost:8797/w
import 'package:eduxal_school/online/recorded.dart';
import 'package:eduxal_school/ui/kit.dart' show schoolTheme;
import 'package:material_ui/material_ui.dart';

void main() => runApp(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: schoolTheme(),
    home: WatchPage(id: 'test', title: 'Ratio and proportion', subtitle: 'Mon 21 Dec 18:00 · Peter Otieno', open: () => Tape.load(Uri.parse(const String.fromEnvironment('TAPE')))),
  ),
);
