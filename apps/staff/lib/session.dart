// Who is signed in and what they may do (GET /system/me), shared by every page.
// Also holds lists many pages share (countries, staff, departments), fetched once per sign-in.

import 'dart:io' show Platform;

import 'package:eduxal_core/eduxal_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'api.dart';
import 'labels.dart';
import 'offline/offline.dart';

enum Status { signedOut, loading, notStaff, suspended, error, ready }

typedef Place = ({int scope, String object});

late final Session session;

class Session extends ChangeNotifier {
  Session(this.tokens) {
    status = tokens.value == null ? Status.signedOut : Status.loading;
    tokens.addListener(_onTokens);
    offlineOrNull?.onAccess = reloadAccess;
    _onTokens();
  }

  final TokenStore tokens;
  Status status = Status.signedOut;
  Json? me;
  Json? account;
  Object? loadError;
  String? _loadedFor;

  void _onTokens() {
    final t = tokens.value;
    if (t == null) {
      _loadedFor = null;
      // Signed out or the session ended: nothing stays on this device for the next person.
      offlineOrNull?.bind(null).catchError((_) {});
      me = null;
      account = null;
      countries.value = const [];
      staffList.value = const [];
      departmentList.value = const [];
      status = Status.signedOut;
      notifyListeners();
      return;
    }
    // A refresh rotates the tokens but keeps the session; load only for a new sign-in.
    if (t.session != _loadedFor) {
      _loadedFor = t.session;
      _begin(t);
    }
  }

  Future<void> _begin(Tokens t) async {
    try {
      // Another account never sees this one's saved answers: the store follows the user in the token.
      await offlineOrNull?.bind(userOfToken(t.access));
    } catch (_) {
      await offlineOrNull?.bind(null).catchError((_) {});
    }
    if (tokens.value?.session == t.session) load();
  }

  /// Roles, permissions or staff status changed: ask again what this person may do. Paused or removed staff end up on
  /// the matching screen, and nothing saved for them stays.
  Future<void> reloadAccess() async {
    try {
      me = await api.me();
      notifyListeners();
      refreshShared();
    } on ApiError catch (e) {
      if (e.code == 'not_staff' || e.code == 'suspended') {
        status = e.code == 'suspended' ? Status.suspended : Status.notStaff;
        me = null;
        await offlineOrNull?.bind(null);
        notifyListeners();
      }
    } catch (_) {
      // offline: the next signal or visit asks again
    }
  }

  Future<void> load() async {
    status = Status.loading;
    loadError = null;
    notifyListeners();
    try {
      // A slow or unreachable server ends in the error screen (with Try again), never an endless wait.
      final r = await Future.wait([api.account(), api.me()]).timeout(const Duration(seconds: 25));
      account = r[0];
      me = r[1];
      status = Status.ready;
      notifyListeners();
      refreshShared();
    } catch (e) {
      if (e is ApiError && e.code == 'not_staff') {
        status = Status.notStaff;
        api.account().then((a) {
          account = a;
          notifyListeners();
        }, onError: (_) {});
      } else if (e is ApiError && e.code == 'suspended') {
        status = Status.suspended;
      } else if (tokens.value == null) {
        status = Status.signedOut;
      } else {
        loadError = e;
        status = Status.error;
      }
      notifyListeners();
    }
  }

  Future<void> refreshMe() async {
    try {
      me = await api.me();
      notifyListeners();
    } catch (_) {
      // keeps the last known access
    }
  }

  void setAccount(Json a) {
    account = {...?account, ...a};
    notifyListeners();
  }

  Future<void> signOut() async {
    try {
      await api.logout();
    } catch (_) {
      // the session ends locally either way
    }
    await tokens.set(null);
  }

  // ---------- permissions (mirrors services/system/src/access.ts) ----------

  List<Json> _held(String resource, String action) => listOf(me?.obj('can')?.obj(resource)?[action]);

  /// Held anywhere at all: decides whether a section or a list shows.
  bool canAny(String resource, String action) => _held(resource, action).isNotEmpty;

  /// Held on the platform, or on any place of `chain` (the target and its ancestors). A grant with an
  /// "only where" condition that the chain alone can settle (`loose`) also needs the chain to reach one of
  /// its `where` nodes; with no chain known, or a condition that needs a route lookup, it counts and the
  /// server decides.
  bool can(String resource, String action, [List<Place> chain = const []]) => _held(resource, action).any((p) {
    final scope = p.i('scope'), object = p.str('object');
    if (!(scope == 5 || chain.any((c) => c.scope == scope && c.object == object))) return false;
    final where = p['where'];
    if (p['of'] == null || p['path'] == '*' || chain.isEmpty || p['loose'] != true || where is! List) return true;
    return chain.any((c) => where.any((w) => w is Map && w['scope'] == c.scope && w['object'] == c.object));
  });

  /// Every resource -> actions held, for the "Your access" summary.
  List<(String, List<String>)> accessSummary() {
    final c = me?.obj('can') ?? {};
    return [for (final e in c.entries) (e.key, (e.value as Map).keys.map((k) => '$k').toList())];
  }

  String get roleLine {
    final r = me?.list('roles') ?? [];
    final places = {for (final x in r) scopeName[x.i('scope')] ?? 'Scope'};
    return '${plural(r.length, 'role')} · ${places.isEmpty ? 'no scope' : places.join(', ')}';
  }

  // ---------- shared lists ----------

  final countries = ValueNotifier<List<Json>>(const []);
  final staffList = ValueNotifier<List<Json>>(const []);
  final departmentList = ValueNotifier<List<Json>>(const []);

  void refreshShared() {
    refreshCountries();
    refreshStaff();
    refreshDepartments();
  }

  /// Staff who may view countries get the staff list (every country, with counts); others the public one.
  Future<void> refreshCountries() async {
    try {
      countries.value = canAny('countries', 'view') ? await api.staffCountries() : await api.countries();
    } catch (_) {}
  }

  Future<void> refreshStaff() async {
    if (!canAny('staff', 'list')) return;
    try {
      staffList.value = await api.staff();
    } catch (_) {}
  }

  Future<void> refreshDepartments() async {
    if (!canAny('departments', 'view')) return;
    try {
      departmentList.value = await api.departments();
    } catch (_) {}
  }

  String countryName(String code) => countries.value.where((c) => c['code'] == code).map((c) => c.str('name')).firstOrNull ?? code;

  /// A department and its ancestors (known when the caller may view departments), for scoped permission checks.
  List<Place> departmentChain(String id) {
    final out = <Place>[];
    final seen = <String>{};
    String? cur = id;
    while (cur != null && seen.add(cur)) {
      out.add((scope: 3, object: cur));
      final c = cur;
      cur = departmentList.value.where((d) => d['id'] == c).map((d) => d.s('parent')).firstOrNull;
    }
    return out;
  }
}

/// The device as the API records it on the session: platform 0 android, 1 ios, 2 web/other, 3 windows.
Json deviceInfo() {
  if (kIsWeb) return {'name': 'Console (web)', 'platform': 2};
  final (name, platform) = Platform.isAndroid
      ? ('Android', 0)
      : Platform.isIOS
      ? ('iPhone', 1)
      : Platform.isWindows
      ? ('Windows', 3)
      : Platform.isMacOS
      ? ('macOS', 2)
      : ('Linux', 2);
  return {'name': 'Console on $name', 'platform': platform};
}

/// Turns "Grade 7 Maths" into "grade-7-maths".
String slugify(String s) {
  var x = s.toLowerCase().replaceAll(RegExp(r'[^\w\s-]'), '').trim().replaceAll(RegExp(r'[\s_]+'), '-').replaceAll(RegExp(r'-+'), '-');
  if (x.length > 40) x = x.substring(0, 40);
  return x.replaceAll(RegExp(r'^-|-$'), '');
}

/// Rebuilds when the session changes (permissions, account).
class SessionBuilder extends StatelessWidget {
  const SessionBuilder({super.key, required this.builder});
  final WidgetBuilder builder;
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: session, builder: (c, _) => builder(c));
}
