// The parts of the school's Settings place and who may see each. Kept free of pages so that the menu (ui/nav.dart), search and links can use
// it without pulling the pages in. A person sees only the parts where they may change something, or read what the school has set.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../screens/finance_settings.dart' show canSetFinanceSettings;
import '../screens/subjects.dart' show mayManageSubjects;

/// One part of Settings: its key (settings.school ...), one-word name and icon.
class SettingsPart {
  const SettingsPart(this.key, this.label, this.icon, this.words);
  final String key;
  final String label;
  final IconData icon;

  /// What people look for when they want this part (search).
  final String words;
  String get link => 'settings.$key';
}

const partSchool = SettingsPart('school', 'School', Icons.apartment_outlined, 'name logo contact type time zone teaching days timetable days week');
const partAcademics = SettingsPart('academics', 'Academics', Icons.school_outlined, 'subjects curriculum grading grades terms calendar promotion own subject joint subject');
const partFinance = SettingsPart('finance', 'Finance', Icons.account_balance_wallet_outlined, 'money currency m-pesa paybill till numbering budget limits accounts rules categories');
const partOnline = SettingsPart('online', 'Online', LucideIcons.monitorPlay, 'online classes lesson length class size recording');
const partIdCards = SettingsPart('idcards', 'ID cards', LucideIcons.idCard, 'student id card design colours contact');
const partRecords = SettingsPart('records', 'Records', LucideIcons.library, 'boarding library limits borrowing books at a time days to keep a book loans');
const partTest = SettingsPart('test', 'Test school', LucideIcons.wandSparkles, 'generated undo clear all test');

/// The days, the time zone and boarding: the school's own facts.
bool maySeeSchoolPart(Access a) => a.owner || a.anywhere('settings', 'days') || a.anywhere('settings', 'zone') || a.anywhere('keeping', 'boarding');
bool maySeeAcademicsPart(Access a) =>
    mayManageSubjects(a) ||
    a.anywhere('terms', 'create') ||
    a.anywhere('terms', 'year') ||
    a.anywhere('settings', 'days') ||
    a.anywhere('settings', 'caps') ||
    a.anywhere('settings', 'calendar') ||
    a.anywhere('settings', 'promotion') ||
    a.anywhere('settings', 'grading');
bool maySeeFinancePart(Access a) => canSetFinanceSettings(a) || a.anywhere('mapping', 'list') || a.anywhere('counters', 'list') || a.anywhere('finrules', 'view') || a.anywhere('categories', 'add') || a.anywhere('fin_limits', 'list');
bool maySeeOnlinePart(Access a) => a.online && a.anywhere('settings', 'online');
bool maySeeIdCardsPart(Access a) => a.owner || a.anywhere('idcard', 'set');
bool maySeeRecordsPart(Access a) => a.anywhere('keeping', 'boarding') || a.anywhere('keeping', 'library');
bool maySeeTestPart(Access a) => a.owner && a.test;

/// The parts of Settings this person may open, in order.
List<SettingsPart> settingsPartsFor(Access a) => [
  if (maySeeSchoolPart(a)) partSchool,
  if (maySeeAcademicsPart(a)) partAcademics,
  if (maySeeFinancePart(a)) partFinance,
  if (maySeeOnlinePart(a)) partOnline,
  if (maySeeIdCardsPart(a)) partIdCards,
  if (maySeeRecordsPart(a)) partRecords,
  if (maySeeTestPart(a)) partTest,
];

/// Whether Settings is a place in the menu for this person.
bool hasSettings(Access a) => settingsPartsFor(a).isNotEmpty;

/// Every page of Settings by name, for search and links: the part, and the words that find what is inside it.
List<({String title, String words, IconData icon, String key})> settingsPages(Access a) => [
  for (final p in settingsPartsFor(a)) (title: '${p.label} settings', words: 'settings ${p.words}', icon: p.icon, key: p.link),
  if (maySeeAcademicsPart(a) && mayManageSubjects(a)) (title: 'Subjects of the school', words: 'settings academics subjects own joint optional add subject', icon: Icons.book_outlined, key: 'settings.academics'),
];
