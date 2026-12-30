// The open school, handed down to every screen: its database, its sync link, and what the
// user can do there. `School.of(context)` reads it; `go(context, page)` opens a drill-down
// screen (full screen on phones, inside the sidebar layout on desktop) keeping the school.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../data/access.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../sync/school.dart';

class SchoolCtx {
  SchoolCtx({required this.id, required this.name, required this.sync, required this.access, required this.currency, required this.openSection});
  final String id;
  final String name;
  final SchoolSync sync;
  final Access access;

  /// e.g. KES; for money().
  final String currency;

  /// Switches the shell to a section by key (today, children, classes, office, school, or an area key).
  final void Function(String key) openSection;

  Db get db => sync.db;
  String get me => access.me;
  List<int> get meBytes => bytesOf(access.me);
  String cash(int? cents) => money(cents ?? 0, currency);
}

/// The open school for the screens below. It also rebuilds them when the school's connection
/// comes or goes, so "needs a connection" notes and buttons follow the network by themselves.
class School extends InheritedNotifier<ValueListenable<bool>> {
  School({super.key, required this.ctx, required super.child}) : super(notifier: ctx.sync.onlineNow);
  final SchoolCtx ctx;

  static SchoolCtx of(BuildContext context) {
    final s = context.dependOnInheritedWidgetOfExactType<School>();
    assert(s != null, 'School.of called outside a school');
    return s!.ctx;
  }

  static SchoolCtx? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<School>()?.ctx;

  @override
  bool updateShouldNotify(School old) => old.ctx != ctx || super.updateShouldNotify(old);
}

/// Opens a drill-down screen. Phones: a full-screen route over the bottom bar. Desktop: inside
/// the content area, so the sidebar stays. Back returns to where the user came from.
Future<T?> go<T>(BuildContext context, Widget page) {
  final ctx = School.maybeOf(context);
  final wrapped = ctx == null ? page : School(ctx: ctx, child: page);
  final nav = Navigator.of(context, rootNavigator: !isWide(context));
  return nav.push<T>(MaterialPageRoute(builder: (_) => wrapped));
}

/// Replaces the screen being shown by another (the step that made something is done: its next page takes its place, so Back does not return to it).
Future<T?> goReplace<T, R>(BuildContext context, Widget page) {
  final ctx = School.maybeOf(context);
  final wrapped = ctx == null ? page : School(ctx: ctx, child: page);
  final nav = Navigator.of(context, rootNavigator: !isWide(context));
  return nav.pushReplacement<T, R>(MaterialPageRoute(builder: (_) => wrapped));
}

/// Watches tables of the open school and rebuilds with `query`'s result.
class SchoolWatch<T> extends StatelessWidget {
  const SchoolWatch({super.key, required this.tables, required this.query, required this.builder});
  final Set<String> tables;
  final T Function(Db db, SchoolCtx s) query;
  final Widget Function(BuildContext context, T value) builder;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return Watch<T>(db: s.db, tables: tables, query: (db) => query(db, s), builder: builder);
  }
}
