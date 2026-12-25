import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart';

import 'session.dart';
import 'ui/app_lock.dart';
import 'ui/home.dart';
import 'ui/kit.dart' show schoolTheme;
import 'ui/sign_in.dart';
import 'ui/update_required.dart';

class EduxalApp extends StatelessWidget {
  const EduxalApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Eduxal',
    debugShowCheckedModeBanner: false,
    theme: schoolTheme(),
    scaffoldMessengerKey: messengerKey,
    builder: toastHost,
    home: ListenableBuilder(
      listenable: session,
      builder: (context, _) => session.status == Status.signedOut
          ? const SignInPage()
          : session.updateRequired
          ? const UpdateRequiredPage()
          : const LockGate(child: HomePage()),
    ),
  );
}
