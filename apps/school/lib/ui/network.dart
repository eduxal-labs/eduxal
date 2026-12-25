// Noticing the network come back at once (Geek, Dec 25: after reconnecting, the fees page still
// said "needs a connection" until he reloaded the schools list). Any change to a network, and the
// app coming back to the foreground, retries the System API and every open school straight away
// instead of waiting out the retry timers (which grow to minutes while offline).

import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';

import '../session.dart';
import 'scope.dart';

class NetWatch with WidgetsBindingObserver {
  NetWatch._();
  static NetWatch? _on;
  // kept for the life of the app
  // ignore: unused_field
  StreamSubscription<List<ConnectivityResult>>? _sub;

  /// Starts watching (after runApp: a platform without the plugin's backend just never reports).
  static void start() {
    if (_on != null) return;
    final w = _on = NetWatch._();
    WidgetsBinding.instance.addObserver(w);
    // guarded: on Linux the plugin talks to NetworkManager over the system bus, and a machine
    // without one fails asynchronously; that must stay quiet (resume and retries still work)
    runZonedGuarded(() {
      w._sub = Connectivity().onConnectivityChanged.listen((r) {
        if (r.any((x) => x != ConnectivityResult.none)) session.netBack();
      }, onError: (Object _) {});
    }, (_, _) {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) session.netBack();
  }
}

/// For a screen that fetched something and failed offline: [whenBackOnline] runs once the
/// school's connection returns (School rebuilds dependents when it flips).
mixin RetryWhenOnline<T extends StatefulWidget> on State<T> {
  bool _wasOnline = true;

  void whenBackOnline();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final on = School.maybeOf(context)?.sync.online ?? true;
    if (on && !_wasOnline) whenBackOnline();
    _wasOnline = on;
  }
}
