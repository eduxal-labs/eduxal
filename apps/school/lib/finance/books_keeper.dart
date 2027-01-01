// Keeps the copy of the books' raw rows (books_copy.dart) filled in the background: when Finance opens, after the device connects, and after the
// school's money tables change (a few seconds after the last change). It never blocks a screen and never shows an error: what fails is tried again at the
// next of those moments.

import 'dart:async';

import '../api.dart';
import '../ui/scope.dart';
import '../data/db.dart';
import 'books_copy.dart';
import 'books_local.dart';

class BooksKeeper {
  BooksKeeper._(this.s) {
    _copy = BooksCopy(s.db, (q) => api.c.get('/schools/${s.id}/books/rows', q));
    s.sync.onlineNow.addListener(_online);
    _sub = s.db.changes.listen((t) {
      if (t.any(_money.contains)) _later();
    });
  }
  final SchoolCtx s;
  late final BooksCopy _copy;
  StreamSubscription<Set<String>>? _sub;
  Timer? _timer;

  static final _by = <String, BooksKeeper>{};

  /// The tables whose change means the books have changed too.
  static const _money = {'payments', 'invoices', 'expenses', 'refunds', 'unmatched', 'waivers', 'spays', 'sinvoices', 'payslips', 'runs', 'remits', 'recons', 'sponsor_pays', 'advances', 'purchases'};

  /// Starts (once for the school) and fills in what is missing, if this person may read the books.
  static void watch(SchoolCtx s) {
    if (!s.access.anywhere('ledger', 'view')) return;
    final k = _by[s.id] ??= BooksKeeper._(s);
    if (!identical(k.s.db, s.db)) {
      // the school was opened again on another file (sign out and in)
      k._stop();
      _by[s.id] = BooksKeeper._(s);
    }
    _by[s.id]!._kick();
  }

  /// The answer worked out on this device, when this page is one of those (books_local.dart) and the first copy is complete; null otherwise (the school is asked).
  static Map<String, Object?>? localAnswer(String school, Db db, String what, Map<String, String> q) {
    final k = _by[school];
    if (k == null || !identical(k.s.db, db) || !BooksLocal.has(what)) return null;
    final local = BooksLocal(db, pay: k.s.access.anywhere('payslips', 'list') || k.s.access.anywhere('payslips', 'view'));
    if (!local.ready) return null;
    try {
      return local.answer(what, q);
    } on BooksLocalError {
      return null;
    }
  }

  void _stop() {
    _timer?.cancel();
    _sub?.cancel();
    s.sync.onlineNow.removeListener(_online);
  }

  void _online() {
    if (s.sync.onlineNow.value) _kick();
  }

  void _later() {
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 4), _kick);
  }

  void _kick() {
    if (!s.sync.online) return;
    unawaited(_copy.run().then((_) {}, onError: (Object _) {}));
  }
}
