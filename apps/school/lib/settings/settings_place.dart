// Settings: one place for everything that is the school's own and not a person's (a person's own settings stay in the account page).
// Parts: School, Academics, Finance, Online, ID cards, Records (settings_parts.dart says who sees which). On a phone the parts are tabs on top;
// on a wide screen they are the children of Settings in the sidebar, so no row of tabs is drawn then. Old links (admin.settings, finance.settings,
// academics.subjects) lead to the part that holds what they meant.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../screens/fin_settings.dart' show FinSettings;
import '../screens/places.dart' show PlaceAt;
import '../ui/kit.dart';
import '../ui/nav.dart' show NavShows;
import '../ui/scope.dart';
import 'academics_part.dart';
import 'parts.dart';
import 'school_part.dart';
import 'settings_parts.dart';

/// The part last used, kept while the app is open.
String? _lastPart;

class SettingsPlace extends StatefulWidget {
  const SettingsPlace({super.key, this.at});
  final PlaceAt? at;
  @override
  State<SettingsPlace> createState() => _SettingsPlaceState();
}

class _SettingsPlaceState extends State<SettingsPlace> {
  String? _part;

  @override
  void initState() {
    super.initState();
    _part = widget.at?.tab;
  }

  @override
  void didUpdateWidget(covariant SettingsPlace old) {
    super.didUpdateWidget(old);
    if (!identical(widget.at, old.at) && widget.at?.tab != null) _part = widget.at!.tab;
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final parts = settingsPartsFor(s.access);
    if (parts.isEmpty) return const SizedBox.shrink();
    final now = parts.firstWhere((p) => p.key == _part, orElse: () => parts.firstWhere((p) => p.key == _lastPart, orElse: () => parts.first));
    final sub = widget.at != null && (widget.at!.tab == null || widget.at!.tab == now.key) ? widget.at!.sub : null;
    final body = KeyedSubtree(key: ValueKey('settings-${now.key}'), child: _page(now, sub));
    if (NavShows.has(context, 'settings') || parts.length < 2) return body;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(isWide(context) ? 32 : 16, isWide(context) ? 22 : 12, isWide(context) ? 32 : 16, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Segments<String>(
              key: const Key('settings-tabs'),
              items: [for (final p in parts) (p.key, p.label)],
              value: now.key,
              expand: false,
              onChanged: (k) => setState(() => _lastPart = _part = k),
            ),
          ),
        ),
        Expanded(child: body),
      ],
    );
  }

  Widget _page(SettingsPart p, String? sub) => switch (p.key) {
    'academics' => AcademicsPart(sub: sub),
    'finance' => SectionPage(children: [FinSettings(start: sub)]),
    'online' => const OnlinePart(),
    'idcards' => const IdCardsPart(),
    'records' => const RecordsPart(),
    'test' => const TestPart(),
    _ => const SchoolPart(),
  };
}
