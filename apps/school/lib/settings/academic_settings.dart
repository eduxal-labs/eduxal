// What Settings > Academics shows of the academic part of the school's settings: the school calendar, promotion and grading. Each is a row that opens its page, and only those
// the person may change are shown. (The Settings place, in lib/settings/, puts them with its own entry, Subjects.)

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../ui/kit.dart';
import '../ui/scope.dart';
import 'academic/calendar_page.dart';
import 'academic/grading_pages.dart';
import 'academic/promotion_data.dart';
import 'academic/promotion_page.dart';
import 'academic/years_data.dart';

/// The rows of the academic settings, for the Academics part of Settings: School calendar, Promotion, Grading. Empty for someone who may change none of them.
List<Widget> academicSettings(BuildContext context) {
  final a = School.of(context).access;
  return [
    if (a.anywhere('settings', 'calendar'))
      SchoolWatch<String>(
        tables: const {'calendar', 'term_plans'},
        query: (db, _) {
          final r = readCalendar(db);
          return r.saved ? calendarWords(r.calendar) : 'Three terms from January, as most schools have them';
        },
        builder: (context, meta) => Item(icon: Icons.calendar_month_outlined, title: 'School calendar', meta: meta, chevron: true, onTap: () => go(context, const CalendarPage())),
      ),
    if (a.anywhere('settings', 'promotion'))
      SchoolWatch<({String words, int waiting})>(
        tables: const {'promotion', 'promotions'},
        query: (db, _) => (words: promotionWords(readPromotion(db)), waiting: db.count('SELECT count(*) FROM promotions WHERE state = $sPrepared')),
        builder: (context, d) => Item(
          icon: Icons.trending_up,
          title: 'Promotion',
          meta: d.words,
          tag: d.waiting > 0 ? 'To confirm' : null,
          tagTint: Tint.amber,
          chevron: true,
          onTap: () => go(context, const PromotionPage()),
        ),
      ),
    if (a.anywhere('settings', 'grading'))
      SchoolWatch<int>(
        tables: const {'school_bands'},
        query: (db, _) => db.count('SELECT count(DISTINCT hex(grade) || coalesce(hex(subject), \'\')) FROM school_bands WHERE retired IS NULL'),
        builder: (context, own) => Item(
          icon: Icons.leaderboard_outlined,
          title: 'Grading',
          meta: own == 0 ? 'The curriculum\'s grading, for every subject' : '${plural(own, 'scale')} of the school\'s own',
          chevron: true,
          onTap: () => go(context, const GradingPage()),
        ),
      ),
  ];
}
