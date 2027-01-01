// The smaller parts of Settings: Online, ID cards, Records and the Test school. Each shows what the school has set, and changes it with the page
// or sheet that already did (they moved here from Administration, the Online page and the Library page).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../idcard/idcard_data.dart' show idDesignOf, idDesigns, readIdSetting;
import '../idcard/idcard_settings.dart' show IdCardSettingsPage, mayChangeIdCard;
import '../online/manage_page.dart' show OnlineRules;
import '../screens/records_data.dart' show loanLimits;
import '../screens/records_library.dart' show editBookLimits;
import '../screens/records_settings.dart' show BoardingSwitch;
import '../testing/generated_page.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'settings_page.dart';

/// Settings > Online: how online classes are made.
class OnlinePart extends StatelessWidget {
  const OnlinePart({super.key});
  @override
  Widget build(BuildContext context) => const SettingsPage(children: [OnlineRules()]);
}

/// Settings > ID cards: the design, colours and contact of the card every student gets.
class IdCardsPart extends StatelessWidget {
  const IdCardsPart({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<({int design, String? contact})>(
      tables: const {'idcard'},
      query: (db, s) {
        final v = readIdSetting(db, s.name);
        return (design: v.design, contact: v.contact);
      },
      builder: (context, v) => SettingsPage(
        children: [
          Group(
            title: 'Student ID',
            top: 0,
            children: [
              Item(
                key: const Key('settings-idcard'),
                icon: LucideIcons.idCard,
                title: 'Student ID card',
                meta: '${idDesigns[idDesignOf(v.design)].name} design${v.contact == null ? '' : ' · contact ${v.contact}'}',
                chevron: true,
                onTap: () => go(context, const IdCardSettingsPage()),
              ),
            ],
          ),
          if (!mayChangeIdCard(s)) const Padding(padding: EdgeInsets.only(top: 14), child: Note('You can see the card. Only the people who keep the school\'s settings can change it.', tint: Tint.muted)),
        ],
      ),
    );
  }
}

/// Settings > Records: boarding on or off, and how many books a person may hold and for how long.
class RecordsPart extends StatelessWidget {
  const RecordsPart({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final may = s.access.anywhere('keeping', 'library');
    return SettingsPage(
      children: [
        const BoardingSwitch(top: 0, title: 'Boarding'),
        if (may || s.access.anywhere('keeping', 'view'))
          SchoolWatch<({int max, int days})>(
            tables: const {'keeping'},
            query: (db, s) => loanLimits(db),
            builder: (context, lim) => Group(
              title: 'Library borrowing',
              top: 22,
              children: [
                Item(key: const Key('settings-books'), icon: Icons.menu_book_outlined, title: 'Books at a time', meta: 'Most one person may hold', right: '${lim.max}', chevron: may, onTap: may ? () => editBookLimits(context) : null),
                Item(icon: Icons.schedule, title: 'Days to keep a book', meta: 'Before it is due back', right: '${lim.days}', chevron: may, onTap: may ? () => editBookLimits(context) : null),
              ],
            ),
          ),
      ],
    );
  }
}

/// Settings > Test school (owners of a Test school): what the generator made, with Undo and Clear all.
class TestPart extends StatelessWidget {
  const TestPart({super.key});
  @override
  Widget build(BuildContext context) => SettingsPage(
    children: [
      Group(
        title: 'Test school',
        top: 0,
        children: [Item(icon: LucideIcons.wandSparkles, title: 'Generated', meta: 'What was made, with Undo', chevron: true, onTap: () => go(context, const GeneratedPage()))],
      ),
    ],
  );
}
