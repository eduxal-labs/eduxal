// Loads data once (and again on demand or when `deps` change), showing a skeleton, an error with retry,
// or the content. The previous data stays on screen while reloading, so lists don't flash.

import 'package:material_ui/material_ui.dart';

import 'basics.dart';

class Loads<T> extends StatefulWidget {
  const Loads({super.key, required this.load, required this.builder, this.deps, this.loading, this.error});
  final Future<T> Function() load;

  /// builder(context, data, reload)
  final Widget Function(BuildContext context, T data, Future<void> Function() reload) builder;

  /// When this changes (==), the data loads again.
  final Object? deps;
  final Widget? loading;
  final Widget Function(Object error, VoidCallback retry)? error;

  @override
  State<Loads<T>> createState() => _LoadsState<T>();
}

class _LoadsState<T> extends State<Loads<T>> {
  T? _data;
  bool _has = false;
  Object? _error;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    _run();
  }

  @override
  void didUpdateWidget(covariant Loads<T> old) {
    super.didUpdateWidget(old);
    if (old.deps != widget.deps) {
      _has = false;
      _data = null;
      _run();
    }
  }

  Future<void> _run() async {
    final seq = ++_seq;
    setState(() => _error = null);
    try {
      final d = await widget.load();
      if (!mounted || seq != _seq) return;
      setState(() {
        _data = d;
        _has = true;
      });
    } catch (e) {
      if (!mounted || seq != _seq) return;
      setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_has) return widget.builder(context, _data as T, _run);
    if (_error != null) return widget.error?.call(_error!, _run) ?? ErrorState(error: _error, retry: _run);
    return widget.loading ?? const Skeleton();
  }
}
