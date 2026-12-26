// Shown instead of everything else when the school servers speak a newer protocol than this app.
// Nothing is lost: changes made on this device stay queued and send after the update.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:url_launcher/url_launcher.dart';
import 'package:eduxal_school/ui/icons.dart';

import '../session.dart';
import 'kit.dart';

class UpdateRequiredPage extends StatelessWidget {
  const UpdateRequiredPage({super.key});

  int get _waiting {
    var n = 0;
    for (final s in session.user.schools()) {
      if (s['membership'] == 1) n += session.school(s['id'] as String).waiting;
    }
    return n;
  }

  @override
  Widget build(BuildContext context) {
    final waiting = _waiting;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: Tint.teal.bg, borderRadius: BorderRadius.circular(20)),
                    child: Icon(LucideIcons.download, size: 30, color: Tint.teal.fg),
                  ),
                  const SizedBox(height: 22),
                  Text('Update Eduxal', style: Ex.heading(size: 26, weight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text('Your schools now need a newer version of the app.', style: Ex.text(size: 15.5, color: kMuted, height: 1.45)),
                  const SizedBox(height: 18),
                  Note(
                    waiting > 0
                        ? '${plural(waiting, 'change')} made on this device ${waiting == 1 ? 'is' : 'are'} safe here and will send after the update.'
                        : 'Everything you did is already with your schools.',
                    tint: Tint.teal,
                    icon: Icons.cloud_done_outlined,
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    height: 52,
                    child: FilledButton(
                      onPressed: () => launchUrl(Uri.parse('https://eduxal.com/download'), mode: LaunchMode.externalApplication),
                      child: const Text('Update'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(onPressed: session.refresh, child: const Text('Refresh')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
