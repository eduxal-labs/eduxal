import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:package_info_plus/package_info_plus.dart';

/// "Version 0.1.0 (52)": the last line of Profile in every Eduxal app. The number in brackets is the
/// build number (the CI run number, also the Android versionCode).
class AppVersion extends StatelessWidget {
  const AppVersion({super.key});
  static final _info = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) => FutureBuilder<PackageInfo>(
    future: _info,
    builder: (c, snap) {
      final i = snap.data;
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Text(
          i == null ? ' ' : 'Version ${i.version} (${i.buildNumber})',
          textAlign: TextAlign.center,
          style: Theme.of(c).textTheme.bodySmall?.copyWith(color: const Color(0xFF6B7280)),
        ),
      );
    },
  );
}
