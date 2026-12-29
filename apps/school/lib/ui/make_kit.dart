// The + button of a page in a Test school, for its owner: it opens into two small round buttons (Manual: what + does today;
// Generate: the sheet that makes the page's rows). On wide screens, and for the small + buttons in headings, the Add buttons
// and the empty pages' add button, the same two choices show as a small menu. Everywhere else + works exactly as before.
// Pages only say which maker they belong to (a [Make]); the kit decides whether the choice is there at all.
import 'dart:math' as math;

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../testing/make.dart';
import 'kit.dart' show kCardBorder;
import 'make_sheet.dart';
import 'scope.dart';

/// Is Generate offered here: an owner of a Test school, and the school says it makes this kind. Until the school has
/// answered (and when it never does, or is an older one) it is not, and + is exactly what it was.
bool canGenerate(BuildContext context, Make? make) {
  final s = School.maybeOf(context);
  if (make == null || s == null || !s.access.owner || !s.access.test) return false;
  return MakeService.of(s.id).offers(make.kind);
}

/// Asks the school what it can make (once in a while) and rebuilds when it answers; [builder] says whether Generate shows.
class MakeGate extends StatefulWidget {
  const MakeGate({super.key, required this.make, required this.builder});
  final Make? make;
  final Widget Function(BuildContext context, bool can) builder;
  @override
  State<MakeGate> createState() => _MakeGateState();
}

class _MakeGateState extends State<MakeGate> {
  MakeService? _svc;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = School.maybeOf(context);
    final want = widget.make != null && s != null && s.access.owner && s.access.test;
    final svc = want ? MakeService.of(s.id) : null;
    if (!identical(svc, _svc)) {
      _svc = svc;
      svc?.ensure();
    }
  }

  @override
  Widget build(BuildContext context) {
    final svc = _svc;
    if (svc == null) return widget.builder(context, false);
    return ListenableBuilder(listenable: svc, builder: (c, _) => widget.builder(c, canGenerate(c, widget.make)));
  }
}

/// A button for pages that only show generated data and have no + (attendance, placing students): the Generate button
/// among the page's actions, in Test schools for their owners only.
class MakeTool extends StatelessWidget {
  const MakeTool({super.key, required this.make});
  final Make make;
  @override
  Widget build(BuildContext context) => MakeGate(
    make: make,
    builder: (c, can) => !can
        ? const SizedBox.shrink()
        : IconButton.outlined(
            key: const Key('makeTool'),
            tooltip: 'Generate ${MakeService.of(School.of(c).id).noun(make.kind)}',
            onPressed: () => openMake(c, make),
            icon: const Icon(Icons.auto_fix_high, size: 18),
            style: IconButton.styleFrom(minimumSize: const Size(36, 36), padding: EdgeInsets.zero, side: const BorderSide(color: kCardBorder)),
          ),
  );
}

/// A button that is a small menu of Manual and Generate in a Test school (for its owner), and just the button elsewhere.
/// [builder] draws the button and gets what to do when it is pressed.
class MakeAnchor extends StatelessWidget {
  const MakeAnchor({super.key, required this.make, required this.onManual, required this.builder, this.manualTip});
  final Make? make;
  final VoidCallback? onManual;
  final Widget Function(BuildContext context, VoidCallback? press) builder;

  /// The page's own words for the manual way ("Admit a student"), as the tooltip.
  final String? manualTip;

  @override
  Widget build(BuildContext context) => MakeGate(
    make: make,
    builder: (c, can) {
      if (!can || onManual == null) return builder(c, onManual);
      final svc = MakeService.of(School.of(c).id);
      return MenuAnchor(
        style: MenuStyle(
          backgroundColor: const WidgetStatePropertyAll(Ex.white),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: kCardBorder))),
        ),
        menuChildren: [
          Tooltip(
            message: manualTip ?? 'Fill in by hand',
            child: MenuItemButton(key: const Key('makeManual'), leadingIcon: const Icon(Icons.edit_outlined, size: 18), onPressed: onManual, child: const Text('Manual')),
          ),
          Tooltip(
            message: 'Generate ${svc.noun(make!.kind)}',
            child: MenuItemButton(key: const Key('makeGenerate'), leadingIcon: const Icon(Icons.auto_fix_high, size: 18), onPressed: () => openMake(c, make!), child: const Text('Generate')),
          ),
        ],
        builder: (c, controller, _) => builder(c, () => controller.isOpen ? controller.close() : controller.open()),
      );
    },
  );
}

/// The round + at the bottom right of a phone page. In a Test school (for its owner) it opens into Manual and Generate.
class MakeFab extends StatefulWidget {
  const MakeFab({super.key, required this.make, required this.tooltip, required this.onManual, this.icon = Icons.add});
  final Make make;
  final String tooltip;
  final VoidCallback? onManual;
  final IconData icon;
  @override
  State<MakeFab> createState() => _MakeFabState();
}

class _MakeFabState extends State<MakeFab> with SingleTickerProviderStateMixin {
  late final _ctl = AnimationController(vsync: this, duration: const Duration(milliseconds: 240), reverseDuration: const Duration(milliseconds: 180));
  final _portal = OverlayPortalController();
  final _link = LayerLink();
  final _focus = FocusNode(debugLabel: 'add');
  LocalHistoryEntry? _entry;
  bool _open = false;

  @override
  void dispose() {
    final e = _entry;
    _entry = null;
    try {
      e?.remove();
    } catch (_) {}
    _ctl.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _still => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _show() {
    if (_open) return;
    _open = true;
    _portal.show();
    // the system Back button (or the back arrow) closes the choice first
    final route = ModalRoute.of(context);
    if (route != null) {
      _entry = LocalHistoryEntry(onRemove: () => _hide(fromBack: true));
      route.addLocalHistoryEntry(_entry!);
    }
    if (_still) {
      _ctl.value = 1;
    } else {
      _ctl.forward();
    }
    setState(() {});
  }

  void _hide({bool fromBack = false}) {
    if (!_open) return;
    _open = false;
    final e = _entry;
    _entry = null;
    if (!fromBack) e?.remove();
    void gone() {
      if (mounted && !_open) _portal.hide();
    }

    if (_still) {
      _ctl.value = 0;
      gone();
    } else {
      _ctl.reverse().whenComplete(gone);
    }
    _focus.requestFocus();
    if (mounted) setState(() {});
  }

  void _pick(VoidCallback? what) {
    _hide();
    what?.call();
  }

  @override
  Widget build(BuildContext context) {
    final svc = MakeService.of(School.of(context).id);
    return CompositedTransformTarget(
      link: _link,
      child: OverlayPortal(
        controller: _portal,
        overlayChildBuilder: (c) => _Dial(
          anim: _ctl,
          link: _link,
          icon: widget.icon,
          manualTip: widget.tooltip,
          generateTip: 'Generate ${svc.noun(widget.make.kind)}',
          onManual: widget.onManual == null ? null : () => _pick(widget.onManual),
          onGenerate: () => _pick(() => openMake(context, widget.make)),
          onClose: _hide,
        ),
        child: ExcludeSemantics(
          excluding: _open,
          child: Opacity(
            opacity: _open ? 0 : 1,
            child: Semantics(
              expanded: _open,
              child: FloatingActionButton(
                key: const Key('addFab'),
                focusNode: _focus,
                heroTag: null,
                tooltip: widget.tooltip,
                onPressed: _show,
                backgroundColor: Ex.ink,
                foregroundColor: Ex.white,
                elevation: 3,
                shape: const CircleBorder(),
                child: Icon(widget.icon, size: 24),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Dial extends StatelessWidget {
  const _Dial({
    required this.anim,
    required this.link,
    required this.icon,
    required this.manualTip,
    required this.generateTip,
    required this.onManual,
    required this.onGenerate,
    required this.onClose,
  });
  final Animation<double> anim;
  final LayerLink link;
  final IconData icon;
  final String manualTip, generateTip;
  final VoidCallback? onManual;
  final VoidCallback onGenerate, onClose;

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): onClose},
      child: FocusScope(
        child: Material(
          type: MaterialType.transparency,
          child: AnimatedBuilder(
            animation: anim,
            builder: (context, _) {
              final v = Curves.easeOutCubic.transform(anim.value);
              return Stack(
                children: [
                  Positioned.fill(
                    child: GestureDetector(
                      key: const Key('makeScrim'),
                      behavior: HitTestBehavior.opaque,
                      onTap: onClose,
                      child: ExcludeSemantics(child: ColoredBox(color: Ex.ink.withValues(alpha: 0.2 * v))),
                    ),
                  ),
                  CompositedTransformFollower(
                    link: link,
                    showWhenUnlinked: false,
                    targetAnchor: Alignment.topRight,
                    followerAnchor: Alignment.bottomRight,
                    offset: const Offset(0, -12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _Mini(key: const Key('makeGenerate'), v: _step(anim.value, 0.2), label: 'Generate', tip: generateTip, icon: Icons.auto_fix_high, onTap: onGenerate, autofocus: true),
                        const SizedBox(height: 12),
                        _Mini(key: const Key('makeManual'), v: _step(anim.value, 0), label: 'Manual', tip: manualTip, icon: Icons.edit_outlined, onTap: onManual),
                      ],
                    ),
                  ),
                  CompositedTransformFollower(
                    link: link,
                    showWhenUnlinked: false,
                    targetAnchor: Alignment.bottomRight,
                    followerAnchor: Alignment.bottomRight,
                    child: Semantics(
                      expanded: true,
                      child: FloatingActionButton(
                        key: const Key('makeClose'),
                        heroTag: null,
                        tooltip: 'Close',
                        onPressed: onClose,
                        backgroundColor: Ex.ink,
                        foregroundColor: Ex.white,
                        elevation: 3,
                        shape: const CircleBorder(),
                        child: Transform.rotate(angle: v * math.pi / 4, child: Icon(icon, size: 24)),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// A small button's own progress: it starts [delay] into the whole, so the two come one after the other.
  static double _step(double t, double delay) => Curves.easeOutBack.transform(((t - delay) / (1 - delay)).clamp(0.0, 1.0));
}

class _Mini extends StatelessWidget {
  const _Mini({super.key, required this.v, required this.label, required this.tip, required this.icon, required this.onTap, this.autofocus = false});
  final double v;
  final String label, tip;
  final IconData icon;
  final VoidCallback? onTap;
  final bool autofocus;
  @override
  Widget build(BuildContext context) {
    final show = v.clamp(0.0, 1.0);
    return IgnorePointer(
      ignoring: show < 0.5,
      child: Opacity(
        opacity: show,
        child: Transform.translate(
          offset: Offset(0, (1 - v) * 18),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: GestureDetector(
                  onTap: onTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: Ex.white,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: kCardBorder),
                      boxShadow: [BoxShadow(color: Ex.ink.withValues(alpha: 0.10), blurRadius: 8, offset: const Offset(0, 2))],
                    ),
                    child: Text(label, style: Ex.text(size: 13.5, weight: FontWeight.w600)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Transform.scale(
                scale: 0.8 + 0.2 * show,
                child: Semantics(
                  label: label,
                  child: FloatingActionButton.small(
                    heroTag: null,
                    tooltip: tip,
                    autofocus: autofocus,
                    onPressed: onTap,
                    backgroundColor: Ex.white,
                    foregroundColor: Ex.ink,
                    elevation: 3,
                    shape: const CircleBorder(),
                    child: Icon(icon, size: 20),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
