// Tab and navigation icons in a lighter stroke. Lucide ships each icon in several weights; the plain one (2 px) looks heavy in the bottom bar
// and the side menu, so those use the 300 weight (1.5 px) of the same icon. One place, so every bar looks the same. The map is a const
// list of the icons the bars use, so a release build still drops every glyph that is never used (an icon built at run time would stop that).

import 'package:eduxal_core/eduxal_core.dart' show LucideIcons;
import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart' show LucideIcons300;

const List<(IconData, IconData)> _light = [
  (LucideIcons.house, LucideIcons300.house),
  (LucideIcons.layoutGrid, LucideIcons300.layoutGrid),
  (LucideIcons.users, LucideIcons300.users),
  (LucideIcons.book, LucideIcons300.book),
  (LucideIcons.graduationCap, LucideIcons300.graduationCap),
  (LucideIcons.wallet, LucideIcons300.wallet),
  (LucideIcons.megaphone, LucideIcons300.megaphone),
  (LucideIcons.landmark, LucideIcons300.landmark),
  (LucideIcons.user, LucideIcons300.user),
  (LucideIcons.keyRound, LucideIcons300.keyRound),
  (LucideIcons.briefcaseMedical, LucideIcons300.briefcaseMedical),
  (LucideIcons.flag, LucideIcons300.flag),
  (LucideIcons.history, LucideIcons300.history),
  (LucideIcons.fileText, LucideIcons300.fileText),
  (LucideIcons.calendar, LucideIcons300.calendar),
  (LucideIcons.heartHandshake, LucideIcons300.heartHandshake),
  (LucideIcons.folderTree, LucideIcons300.folderTree),
  (LucideIcons.settings, LucideIcons300.settings),
  (LucideIcons.video, LucideIcons300.video),
  (LucideIcons.monitorPlay, LucideIcons300.monitorPlay),
  (LucideIcons.library, LucideIcons300.library),
  (LucideIcons.flaskConical, LucideIcons300.flaskConical),
  (LucideIcons.bedDouble, LucideIcons300.bedDouble),
  (LucideIcons.utensils, LucideIcons300.utensils),
  (LucideIcons.package, LucideIcons300.package),
  (LucideIcons.wrench, LucideIcons300.wrench),
];

/// The light-stroke version of a tab or navigation icon (the icon itself when it has none).
IconData lightTab(IconData icon) {
  for (final (heavy, light) in _light) {
    if (heavy == icon) return light;
  }
  return icon;
}
