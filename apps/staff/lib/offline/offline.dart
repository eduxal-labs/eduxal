// Wires the Console's saved answers, the change signal and the "offline" sign together.

import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'live.dart';
import 'rules.dart';
import 'store.dart';

export 'live.dart';
export 'rules.dart';
export 'store.dart';

/// Saved answers and the signal; created in main() and in tests.
class Offline {
  Offline(this.client, this.server, {Live? live}) : cache = ReadCache() {
    applyRules(cache);
    client.cache = cache;
    client.onWrote = (method, path) {
      if (kindOfPath(path) == null || path.endsWith('/lookup')) return;
      // Our own write: what it touched is stale now. The page that wrote reloads itself.
      cache.markStale((key, p) => touchedByWrite(path, p), quiet: true);
    };
    this.live = live ?? Live(client, cache, onAccess: () async => await onAccess?.call());
  }
  final ApiClient client;
  final String server;
  final ReadCache cache;
  late final Live live;

  /// Set by the session: reload what you may do after access changed.
  Future<void> Function()? onAccess;

  /// Sign-out: forget what is held in memory elsewhere.
  void Function()? onForget;

  /// Signed in as `user` (or out when null): opens that user's file, or removes every file.
  Future<void> bind(String? user) async {
    if (user == null) {
      onForget?.call();
      await live.stop();
      await ConsoleStore.wipe(cache, server: server);
    } else {
      await ConsoleStore.bind(cache, server: server, user: user);
      await live.start();
    }
  }
}

Offline? _offline;
set offline(Offline o) => _offline = o;
Offline get offline => _offline!;

/// Null in tests that do not set it up.
Offline? get offlineOrNull => _offline;

/// Wraps the page in the shell: loads it again when a signal says what it shows changed, and shows a small sign
/// when the device is offline.
class LivePage extends StatefulWidget {
  const LivePage({super.key, required this.location, required this.child});
  final String location;
  final Widget child;
  @override
  State<LivePage> createState() => _LivePageState();
}

class _LivePageState extends State<LivePage> {
  int _shownGen = 0;
  Timer? _later;

  ReadCache get _cache => offline.cache;

  @override
  void initState() {
    super.initState();
    _shownGen = _cache.generation;
    _cache.addListener(_changed);
  }

  @override
  void didUpdateWidget(covariant LivePage old) {
    super.didUpdateWidget(old);
    // A new page: what it reads starts afresh.
    if (old.location != widget.location) _cache.shown.clear();
  }

  @override
  void dispose() {
    _cache.removeListener(_changed);
    _later?.cancel();
    super.dispose();
  }

  void _changed() {
    if (_cache.generation == _shownGen) return;
    _later?.cancel();
    // A short pause so a burst of signals is one reload.
    _later = Timer(const Duration(milliseconds: 400), _reload);
  }

  bool get _busy {
    final f = FocusManager.instance.primaryFocus?.context;
    if (f != null && f.findAncestorWidgetOfExactType<EditableText>() != null) return true;
    final r = ModalRoute.of(context);
    return r != null && !r.isCurrent;
  }

  void _reload() {
    if (!mounted) return;
    // Never pull a page out from under someone typing or looking at a dialog: wait.
    if (_busy) {
      _later = Timer(const Duration(seconds: 2), _reload);
      return;
    }
    setState(() => _shownGen = _cache.generation);
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      KeyedSubtree(key: ValueKey(_shownGen), child: widget.child),
      const Positioned(top: 6, right: 12, child: OfflineSign()),
    ],
  );
}

String agoText(int ms) {
  final d = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(ms));
  if (d.inMinutes < 1) return 'just now';
  if (d.inHours < 1) return '${d.inMinutes} min ago';
  if (d.inDays < 1) return '${d.inHours} h ago';
  return '${d.inDays} d ago';
}

/// "Offline - saved data from 3 min ago"; tap to check the connection. Nothing shows while online.
class OfflineSign extends StatelessWidget {
  const OfflineSign({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: offline.client.online,
    builder: (context, on, _) {
      if (on) return const SizedBox.shrink();
      final at = offline.cache.lastAt;
      return Semantics(
        label: 'Offline. Tap to check the connection.',
        child: GestureDetector(
          onTap: () async {
            if (await offline.client.probe()) offline.live.nudge();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: Ex.ink.withValues(alpha: .86), borderRadius: BorderRadius.circular(99)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.cloudOff, size: 14, color: Color(0xFFFFFFFF)),
                const SizedBox(width: 6),
                Text(at == 0 ? 'Offline' : 'Offline · saved ${agoText(at)}', style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 12, decoration: TextDecoration.none)),
              ],
            ),
          ),
        ),
      );
    },
  );
}
