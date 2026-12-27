// Small building blocks shared by every page: chips, avatars, empty and error states, headings, facts.

import 'dart:async';
import 'dart:math' as math;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:http/http.dart' as http;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import '../icons.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../api/client.dart';
import '../format.dart';
import '../theme.dart';

class ToneChip extends StatelessWidget {
  const ToneChip(this.text, {super.key, this.tone = Tone.off, this.icon});
  final String text;
  final Tone tone;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(color: tone.bg, borderRadius: BorderRadius.circular(999)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 13, color: tone.fg), const SizedBox(width: 4)],
        Text(
          text,
          style: Ex.text(size: 12, weight: FontWeight.w600, color: tone.fg),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    ),
  );
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.label, {super.key});
  final Label label;
  @override
  Widget build(BuildContext context) => ToneChip(label.$1, tone: label.$2);
}

/// The mark on a Test school wherever it is shown: a school with both the offline and online features that never reaches anyone outside.
class TestBadge extends StatelessWidget {
  const TestBadge({super.key});
  @override
  Widget build(BuildContext context) => const ToneChip('Test', tone: Tone.info);
}

/// School mark colours, as on the web (picked from the school id).
const _palette = [Color(0xFF141A4A), Color(0xFF00695C), Color(0xFF2A3170), Color(0xFF7A4D00), Color(0xFF00574D), Color(0xFF5A3A8A)];

/// A person's initials: teal on soft teal, round (as the web's avatar). [square] gives a school-style mark.
class Initials extends StatelessWidget {
  const Initials({super.key, required this.name, this.size = 36, this.square = false, this.seed});
  final String name;
  final double size;
  final bool square;

  /// What picks a square mark's colour (the school id on the web); defaults to the name.
  final String? seed;
  @override
  Widget build(BuildContext context) {
    if (square) {
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: _palette[hashIndex(seed ?? name, _palette.length)], borderRadius: BorderRadius.circular((size / 4).roundToDouble())),
        child: Text(
          initials(name),
          style: Ex.heading(size: (size * 0.36).roundToDouble(), color: Colors.white).copyWith(letterSpacing: -0.01 * size * 0.36),
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: Ex.tealSoft, shape: BoxShape.circle),
      child: Text(
        initials(name),
        style: Ex.text(size: (size * 0.34).roundToDouble(), weight: FontWeight.w700, color: Ex.tealInk),
      ),
    );
  }
}

/// Loaded photo bytes, kept for the app's life, keyed by user id and upload stamp.
final Map<String, Future<Uint8List?>> _photos = {};

void forgetPhoto(String id) => _photos.removeWhere((k, _) => k.startsWith('$id:'));

/// A person's photo when they have one (photo is its upload stamp), else their initials.
class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.name, this.id, this.photo, this.size = 36, this.load});
  final String name;
  final String? id;
  final int? photo;
  final double size;

  /// Fetches the photo bytes (e.g. GET /users/{id}/photo).
  final Future<Uint8List> Function(String id)? load;

  @override
  Widget build(BuildContext context) {
    final fallback = Initials(name: name, size: size);
    if (id == null || photo == null || load == null) return fallback;
    final key = '$id:$photo';
    final f = _photos.putIfAbsent(key, () => load!(id!).then<Uint8List?>((b) => b).catchError((_) => null));
    return FutureBuilder<Uint8List?>(
      future: f,
      builder: (context, snap) {
        final b = snap.data;
        if (b == null || b.isEmpty) return fallback;
        return ClipOval(
          child: Image.memory(b, width: size, height: size, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, _, _) => fallback),
        );
      },
    );
  }
}

/// A school's logo slot: initials on a colour until schools carry logos.
class SchoolMark extends StatelessWidget {
  const SchoolMark({super.key, required this.name, this.id, this.size = 40});
  final String name;
  final String? id;
  final double size;
  @override
  Widget build(BuildContext context) => Initials(name: name, size: size, square: true, seed: id);
}

class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.rows = 5, this.height = 52});
  final int rows;
  final double height;
  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading',
    child: FadeTransition(
      opacity: Tween(begin: 0.45, end: 1.0).animate(_c),
      child: Column(
        children: [
          for (var i = 0; i < widget.rows; i++)
            Container(
              height: widget.height - 12,
              margin: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(color: Ex.paper3, borderRadius: BorderRadius.circular(10)),
            ),
        ],
      ),
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, this.icon = Icons.inbox_outlined, required this.title, this.body, this.action});
  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: Ex.paper3, borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: Ex.muted, size: 22),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: Ex.text(size: 15, weight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
          if (body != null) ...[
            const SizedBox(height: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Text(
                body!,
                style: Ex.text(size: 15, color: Ex.muted, height: 1.5),
                textAlign: TextAlign.center,
              ),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 14), action is Tip ? _EmptyAdd(child: action!) : action!],
        ],
      ),
    ),
  );
}

/// How many empty states on screen hold their page's add button. While any does, the shell hides the page's
/// floating button, so an empty page has one way to add (Geek, Dec 25: the + sits in the empty state).
final emptyAdds = ValueNotifier<int>(0);

class _EmptyAdd extends StatefulWidget {
  const _EmptyAdd({required this.child});
  final Widget child;
  @override
  State<_EmptyAdd> createState() => _EmptyAddState();
}

class _EmptyAddState extends State<_EmptyAdd> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => emptyAdds.value++);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.addPostFrameCallback((_) => emptyAdds.value--);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// A failure that a working connection would fix (no network, a timeout, the server briefly away).
bool isOffline(Object? e) => e is http.ClientException || e is TimeoutException || (e is ApiError && e.status >= 502 && e.status <= 504);

/// Could not load. When the cause is the connection, it reloads by itself as soon as the device is back on a
/// network, when the app comes back to the front, and every few seconds meanwhile (up to 15 s apart), so a page
/// that failed offline recovers without a tap.
class ErrorState extends StatefulWidget {
  const ErrorState({super.key, required this.error, this.retry});
  final Object? error;
  final VoidCallback? retry;
  @override
  State<ErrorState> createState() => _ErrorStateState();
}

class _ErrorStateState extends State<ErrorState> with WidgetsBindingObserver {
  StreamSubscription<List<ConnectivityResult>>? _net;
  Timer? _timer;
  int _tries = 0;

  bool get _auto => widget.retry != null && isOffline(widget.error);

  @override
  void initState() {
    super.initState();
    _watch();
  }

  @override
  void didUpdateWidget(ErrorState old) {
    super.didUpdateWidget(old);
    if (_auto && _net == null) _watch();
    if (!_auto) _stop();
  }

  void _watch() {
    if (!_auto) return;
    WidgetsBinding.instance.addObserver(this);
    try {
      _net = Connectivity().onConnectivityChanged.listen((r) {
        if (r.any((x) => x != ConnectivityResult.none)) _retry();
      });
    } catch (_) {
      // No connectivity plugin on this platform: the timer still retries.
    }
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    final secs = [3, 6, 10, 15][_tries.clamp(0, 3)];
    _timer = Timer(Duration(seconds: secs), _retry);
  }

  void _retry() {
    if (!mounted || !_auto) return;
    _tries++;
    widget.retry!();
    if (mounted) _schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _retry();
  }

  void _stop() {
    _net?.cancel();
    _net = null;
    _timer?.cancel();
    _timer = null;
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.error;
    // No access: trying again changes nothing, so no button.
    final denied = e is ApiError && e.status == 403;
    return EmptyState(
      icon: _auto ? LucideIcons.wifiOff : (denied ? LucideIcons.lock : Icons.error_outline),
      title: _auto ? 'Waiting for a connection' : (denied ? 'You do not have access to this' : 'Could not load this'),
      body: _auto ? 'This page loads by itself as soon as Eduxal can be reached.' : errorText(e),
      action: widget.retry == null || denied
          ? null
          : OutlinedButton.icon(onPressed: widget.retry, icon: const Icon(Icons.refresh, size: 18), label: const Text('Retry')),
    );
  }
}

/// Page title, an optional line under it, and actions on the right (wrapping under on phones).
/// The page's floating button (bottom right), set by [PageHead] from its primary action or by [PageFab];
/// the app's shell shows it.
final pageFab = ValueNotifier<Widget?>(null);

/// A page's icon actions shown in the phone app bar (beside the profile avatar), so no line of the page holds
/// only icon buttons (Geek, Dec 25). The app's phone shell draws it; set through [PageBar].
final pageBar = ValueNotifier<Widget?>(null);

/// A 56 px ink floating button for [pageFab].
class FabButton extends StatelessWidget {
  const FabButton({super.key, required this.icon, required this.label, this.onPressed, this.hint});
  final IconData icon;
  final String label;
  final String? hint;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: Semantics(
      button: true,
      label: hint ?? label,
      child: Material(
        color: Ex.ink,
        shape: const CircleBorder(),
        elevation: 3,
        shadowColor: Ex.ink.withValues(alpha: 0.35),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(width: 56, height: 56, child: Icon(icon, size: 24, color: Colors.white)),
        ),
      ),
    ),
  );
}

class PageHead extends StatelessWidget {
  const PageHead({super.key, required this.title, this.sub, this.actions = const [], this.back});
  final String title;
  final String? sub;
  final List<Widget> actions;

  /// Shown as a back link above the title (drill-downs).
  final Widget? back;
  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    // The primary action floats at the bottom right on every width (Geek, Dec 20; as the web).
    final primary = actions.whereType<Tip>().where((t) => t.primary).firstOrNull;
    final rest = [
      for (final a in actions)
        if (a != primary) a,
    ];
    final fab = primary == null ? null : FabButton(icon: primary.icon, label: primary.label, hint: primary.hint, onPressed: primary.onPressed);
    if (!wide) {
      // Phones (Geek, Dec 20): the app bar already names the page, so no title or description here, except on
      // drill-downs, where the title names the item. The primary action becomes the floating button.
      // With no drill-down title, icon actions go up into the app bar rather than alone on a line.
      if (back == null && rest.isNotEmpty && rest.every((a) => a is Tip)) {
        return PageFab(
          fab: fab,
          child: PageBar(
            bar: TipGroup(tips: rest.cast<Tip>(), keep: 2, spacing: 6),
            child: const SizedBox(height: 4),
          ),
        );
      }
      return PageFab(
        fab: fab,
        child: back == null && rest.isEmpty
            ? const SizedBox(height: 4)
            : Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: back == null
                          ? const SizedBox.shrink()
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                back!,
                                const SizedBox(height: 6),
                                Text(title, style: Ex.heading(size: 24, weight: FontWeight.w800)),
                              ],
                            ),
                    ),
                    if (rest.isNotEmpty) ...[const SizedBox(width: 12), Wrap(spacing: 8, runSpacing: 8, children: rest)],
                  ],
                ),
              ),
      );
    }
    // Wide screens: the title only (no description above the content, as the web).
    final head = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (back != null) ...[back!, const SizedBox(height: 6)],
        Text(title, style: Ex.heading(size: 28, weight: FontWeight.w800)),
      ],
    );
    return PageFab(
      fab: fab,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: head),
            if (rest.isNotEmpty) ...[const SizedBox(width: 12), Wrap(spacing: 8, runSpacing: 8, children: rest)],
          ],
        ),
      ),
    );
  }
}

/// Puts [fab] in [pageFab] while this is on screen (null clears it).
class PageFab extends StatefulWidget {
  const PageFab({super.key, required this.fab, this.child = const SizedBox.shrink()});
  final Widget? fab;
  final Widget child;
  @override
  State<PageFab> createState() => _PageFabState();
}

class _PageFabState extends State<PageFab> {
  Widget? _last;

  /// Sets its button; with none, clears only a button it set itself (another on the page may own the slot).
  void _set() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    final fab = widget.fab;
    if (fab != null) {
      pageFab.value = _last = fab;
    } else if (_last != null) {
      if (identical(pageFab.value, _last)) pageFab.value = null;
      _last = null;
    }
  });

  @override
  void initState() {
    super.initState();
    _set();
  }

  @override
  void didUpdateWidget(PageFab oldWidget) {
    super.didUpdateWidget(oldWidget);
    _set();
  }

  @override
  void dispose() {
    final mine = _last ?? widget.fab;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mine != null && identical(pageFab.value, mine)) pageFab.value = null;
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Puts [bar] in the phone app bar while it is shown (see [pageBar]); clears it when it goes.
class PageBar extends StatefulWidget {
  const PageBar({super.key, required this.bar, this.child = const SizedBox.shrink()});
  final Widget? bar;
  final Widget child;
  @override
  State<PageBar> createState() => _PageBarState();
}

class _PageBarState extends State<PageBar> {
  Widget? _last;

  void _set() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    final bar = widget.bar;
    if (bar != null) {
      pageBar.value = _last = bar;
    } else if (_last != null) {
      if (identical(pageBar.value, _last)) pageBar.value = null;
      _last = null;
    }
  });

  @override
  void initState() {
    super.initState();
    _set();
  }

  @override
  void didUpdateWidget(PageBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _set();
  }

  @override
  void dispose() {
    final mine = _last ?? widget.bar;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mine != null && identical(pageBar.value, mine)) pageBar.value = null;
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// A small heading over a block of a page.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing, this.top = 22});
  final String text;
  final Widget? trailing;
  final double top;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top, bottom: 8),
    child: Row(
      children: [
        Expanded(child: Text(text, style: Ex.heading(size: 18))),
        ?trailing,
      ],
    ),
  );
}

/// A label and its value, as in a detail panel.
class Fact extends StatelessWidget {
  const Fact(this.k, this.child, {super.key});
  Fact.text(this.k, String v, {super.key}) : child = SelectableText(v, style: Ex.text(size: 14));
  final String k;
  final Widget child;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 130,
          child: Text(k, style: Ex.text(size: 13.5, color: Ex.muted)),
        ),
        Expanded(
          child: DefaultTextStyle.merge(style: Ex.text(size: 14), child: child),
        ),
      ],
    ),
  );
}

/// An icon button with a tooltip that is also its accessible label: the web's round `.ib`
/// (40 px, or 32 px when [size] is under 20). [primary] is the filled ink one (e.g. a page's +).
class Tip extends StatelessWidget {
  const Tip({super.key, required this.icon, required this.label, this.onPressed, this.danger = false, this.size = 20, this.primary = false, this.hint});
  final IconData icon;

  /// One word (Geek, Dec 26), shown as the tooltip, caption or pill text.
  final String label;

  /// What screen readers say when one word is not enough to tell two buttons apart ("Add a part").
  final String? hint;
  final VoidCallback? onPressed;
  final bool danger;
  final double size;
  final bool primary;
  @override
  Widget build(BuildContext context) {
    final small = size < 20;
    final d = small ? 32.0 : 40.0;
    final on = onPressed != null;
    final fg = primary ? (on ? Colors.white : Ex.faint) : (danger ? Ex.redInk : Ex.ink);
    final bg = primary ? (on ? Ex.ink : Ex.paper3) : Ex.white;
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: hint ?? label,
        child: SizedBox(
          width: d,
          height: d,
          child: Material(
            color: bg,
            shape: CircleBorder(side: BorderSide(color: primary ? (on ? Ex.ink : Ex.line) : Ex.line3)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              hoverColor: primary ? Ex.ink2 : (danger ? Ex.redSoft : Ex.paper3),
              child: Center(
                child: Icon(icon, size: small ? 16 : 18, color: on || primary ? fg : fg.withValues(alpha: 0.55)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A row of icon buttons that stays short on phones: on wide screens every [Tip] shows; on phones the
/// first [keep] show and the rest move into a ⋯ menu (icon + label, danger items in red).
/// Only enabled tips go into the menu; with [keep] + 1 or fewer tips everything shows as is.
class TipGroup extends StatelessWidget {
  const TipGroup({super.key, required this.tips, this.keep = 2, this.spacing = 8});
  final List<Tip> tips;
  final int keep;
  final double spacing;
  @override
  Widget build(BuildContext context) {
    final shown = isWide(context) || tips.length <= keep + 1 ? tips : tips.take(keep).toList();
    final rest = shown.length == tips.length ? const <Tip>[] : tips.skip(keep).toList();
    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ...shown,
        if (rest.isNotEmpty) MoreTips(tips: rest, small: tips.first.size < 20),
      ],
    );
  }
}

/// A ⋯ button whose menu lists the given tips by icon and label.
class MoreTips extends StatelessWidget {
  const MoreTips({super.key, required this.tips, this.small = false, this.icon = LucideIcons.ellipsis, this.label = 'More'});
  final List<Tip> tips;
  final bool small;

  /// The button that opens the menu (⋯ by default; + for an "add which kind" menu).
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => MenuAnchor(
    alignmentOffset: const Offset(0, 6),
    style: MenuStyle(
      backgroundColor: const WidgetStatePropertyAll(Ex.white),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Ex.line),
        ),
      ),
      padding: const WidgetStatePropertyAll(EdgeInsets.all(6)),
    ),
    menuChildren: [
      for (final t in tips)
        MenuItemButton(
          leadingIcon: Icon(t.icon, size: 18, color: t.danger ? Ex.redInk : Ex.ink),
          // Run the action once the menu has closed: straight from the item, the first tap could be lost
          // while the menu closed and a second one then opened two prompts (Geek, Dec 26).
          onPressed: t.onPressed == null ? null : () => WidgetsBinding.instance.addPostFrameCallback((_) => t.onPressed!()),
          child: Text(t.label, style: Ex.text(size: 14.5, color: t.danger ? Ex.redInk : Ex.ink)),
        ),
    ],
    builder: (context, ctl, _) => Tip(icon: icon, label: label, size: small ? 16 : 20, onPressed: () => ctl.isOpen ? ctl.close() : ctl.open()),
  );
}

/// One row of a list: lines between rows, no cards.
class LineTile extends StatelessWidget {
  const LineTile({super.key, this.leading, required this.title, this.subtitle, this.trailing, this.onTap, this.selected = false, this.dense = false});
  final Widget? leading;
  final Widget title;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool selected;
  final bool dense;
  @override
  Widget build(BuildContext context) {
    // Inside a Group the group draws the lines and corners.
    final grouped = InGroup.of(context);
    return Material(
      color: selected ? (grouped ? Ex.tealSoft.withValues(alpha: 0.45) : Ex.white) : Colors.transparent,
      borderRadius: grouped ? null : BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        hoverColor: grouped ? Ex.paper : Ex.white,
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              bottom: grouped ? BorderSide.none : const BorderSide(color: Ex.line2),
              // The web marks the open row with a teal bar on its left edge.
              left: selected ? const BorderSide(color: Ex.teal, width: 3) : BorderSide.none,
            ),
          ),
          constraints: BoxConstraints(minHeight: dense ? 52 : 60),
          padding: grouped
              ? EdgeInsets.fromLTRB(selected ? 13 : 16, dense ? 8 : 10, 14, dense ? 8 : 10)
              : EdgeInsets.fromLTRB(selected ? 5 : 8, dense ? 9 : 12, 8, dense ? 9 : 12),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 14)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DefaultTextStyle.merge(
                      // Thin and compact (Geek, Dec 21): regular-medium weight, one line each.
                      style: Ex.text(size: 15, weight: FontWeight.w500, height: 1.35),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      child: title,
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      DefaultTextStyle.merge(
                        style: Ex.text(size: 13, color: Ex.muted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        child: subtitle!,
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 10), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Tabs as a segmented button group (as shadcn's Tabs): a soft grey track with the chosen one on a white
/// raised button, optional counts in muted text. On a narrow screen the tabs tighten (less padding, then a
/// slightly smaller label) so the whole row fits a phone without scrolling; only if even that is too wide
/// does the row scroll sideways.
class FilterTabs<T> extends StatefulWidget {
  const FilterTabs({super.key, required this.value, required this.options, required this.onChanged});
  final T value;
  final List<(T, String, Object?)> options;
  final ValueChanged<T> onChanged;
  @override
  State<FilterTabs<T>> createState() => _FilterTabsState<T>();
}

/// The white thumb glides from the old tab to the new one (and resizes) with a soft ease, instead of the
/// old tab fading out while the new one pops in (Geek, Dec 21: "clean and smooth", not fast and shaky).
class _FilterTabsState<T> extends State<FilterTabs<T>> {
  static const _move = Duration(milliseconds: 320);
  static const _curve = Curves.easeInOutCubic;
  final _row = GlobalKey();
  List<GlobalKey> _keys = [];

  /// Left and width of each tab inside the track, once laid out.
  List<(double, double)>? _rects;

  /// Pages often rebuild their tabs in a new place when the tab changes (another list under the same
  /// tabs), which makes a new state. The thumb then starts where the same tab set last showed it.
  static final _last = <String, (double, double)>{};
  String get _id => widget.options.map((o) => o.$2).join('|');
  (double, double)? _start;

  @override
  void initState() {
    super.initState();
    _start = _last[_id];
  }

  void _measure() {
    final row = _row.currentContext?.findRenderObject() as RenderBox?;
    if (row == null || !row.hasSize) return;
    final rects = <(double, double)>[];
    for (final k in _keys) {
      final b = k.currentContext?.findRenderObject() as RenderBox?;
      if (b == null || !b.hasSize) return;
      rects.add((b.localToGlobal(Offset.zero, ancestor: row).dx, b.size.width));
    }
    final old = _rects;
    final same = old != null && old.length == rects.length && [for (var k = 0; k < rects.length; k++) old[k] == rects[k]].every((x) => x);
    if (!same && mounted) setState(() => _rects = rects);
    if (_start != null) {
      // Show the old spot for one frame, then glide to the chosen tab.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _start = null);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_keys.length != widget.options.length) _keys = [for (final _ in widget.options) GlobalKey()];
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    final at = widget.options.indexWhere((o) => o.$1 == widget.value);
    final rects = _rects;
    final target = rects != null && at >= 0 && at < rects.length ? rects[at] : null;
    if (target != null) _last[_id] = target;
    final thumb = target == null ? null : _start ?? target;
    return LayoutBuilder(builder: (context, box) => _track(context, box.maxWidth, thumb));
  }

  /// The roomiest (padding, label size) that fits [width].
  (double, double) _fit(BuildContext context, double width) {
    if (!width.isFinite) return (14, 14);
    final scaler = MediaQuery.textScalerOf(context);
    double natural(double size) {
      var sum = 0.0;
      for (final o in widget.options) {
        final tp = TextPainter(
          text: TextSpan(
            children: [
              TextSpan(
                text: o.$2,
                style: Ex.text(size: size, weight: FontWeight.w600),
              ),
              if (o.$3 != null)
                TextSpan(
                  text: ' ${o.$3}',
                  style: Ex.text(size: size - 0.5, weight: FontWeight.w500),
                ),
            ],
          ),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
          maxLines: 1,
        )..layout();
        sum += tp.width;
      }
      return sum;
    }

    final n = widget.options.length;
    for (final (pad, size) in const [(14.0, 14.0), (11.0, 14.0), (8.0, 14.0), (8.0, 13.0), (6.0, 12.5)]) {
      if (natural(size) + n * pad * 2 + 8 + 2 <= width) return (pad, size);
    }
    return (6, 12.5);
  }

  Widget _track(BuildContext context, double width, (double, double)? thumb) {
    final (pad, size) = _fit(context, width);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: Ex.paper3, borderRadius: BorderRadius.circular(12)),
            child: Stack(
              children: [
                if (thumb != null)
                  AnimatedPositioned(
                    duration: _move,
                    curve: _curve,
                    left: thumb.$1,
                    width: thumb.$2,
                    top: 0,
                    bottom: 0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Ex.white,
                        borderRadius: BorderRadius.circular(9),
                        boxShadow: [BoxShadow(color: Ex.ink.withValues(alpha: 0.08), blurRadius: 3, offset: const Offset(0, 1))],
                      ),
                    ),
                  ),
                Row(
                  key: _row,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final (i, o) in widget.options.indexed)
                      _Tab(
                        key: _keys[i],
                        label: o.$2,
                        count: o.$3,
                        on: o.$1 == widget.value,
                        pad: pad,
                        size: size,
                        // Until measured, the chosen tab paints its own white background.
                        solo: thumb == null && _start == null,
                        onTap: () => widget.onChanged(o.$1),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatefulWidget {
  const _Tab({super.key, required this.label, required this.count, required this.on, required this.onTap, this.solo = false, this.pad = 14, this.size = 14});
  final double pad;
  final double size;
  final String label;
  final Object? count;
  final bool on;
  final bool solo;
  final VoidCallback onTap;
  @override
  State<_Tab> createState() => _TabState();
}

class _TabState extends State<_Tab> {
  bool _hover = false;
  @override
  Widget build(BuildContext context) => Semantics(
    selected: widget.on,
    button: true,
    child: MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 34),
          padding: EdgeInsets.symmetric(horizontal: widget.pad, vertical: 7),
          decoration: widget.on && widget.solo ? BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(9)) : null,
          // Same weight on and off, so no tab changes width while the thumb moves; only the colour eases.
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeInOut,
            style: Ex.text(size: widget.size, weight: FontWeight.w600, color: widget.on || _hover ? Ex.ink : Ex.muted),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: widget.label),
                  if (widget.count != null)
                    TextSpan(
                      text: ' ${widget.count}',
                      style: Ex.text(size: widget.size - 0.5, weight: FontWeight.w500, color: Ex.muted),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Content width cap and page padding.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.child, this.max = 1180});
  final Widget child;
  final double max;
  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: max),
        // Phones with a floating button: room under the last row so the button never covers it.
        child: ValueListenableBuilder<Widget?>(
          valueListenable: pageFab,
          builder: (context, fab, _) =>
              Padding(padding: EdgeInsets.fromLTRB(wide ? 32 : 16, wide ? 28 : 16, wide ? 32 : 16, fab != null ? 96 : 32), child: child),
        ),
      ),
    );
  }
}

/// A stat with a label, as in the overview's totals.
class Stat extends StatelessWidget {
  const Stat({super.key, required this.label, required this.value, this.icon, this.onTap});
  final String label;
  final String value;
  final IconData? icon;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(14),
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Ex.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Ex.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[Icon(icon, size: 18, color: Ex.tealInk), const SizedBox(width: 6)],
              Expanded(
                child: Text(
                  label,
                  style: Ex.text(size: 13, color: Ex.muted, weight: FontWeight.w500),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(value, style: Ex.heading(size: 26, weight: FontWeight.w800)),
        ],
      ),
    ),
  );
}

/// A search box as on the web: a white pill with a thin line, a search icon and no label.
InputDecoration searchDecoration(String hint, {Widget? suffix}) {
  final pill = OutlineInputBorder(
    borderRadius: BorderRadius.circular(999),
    borderSide: const BorderSide(color: Ex.line),
  );
  return InputDecoration(
    hintText: hint,
    hintStyle: Ex.text(size: 15, color: Ex.muted),
    prefixIcon: const Padding(
      padding: EdgeInsets.only(left: 14, right: 8),
      child: Icon(Icons.search, size: 18, color: Ex.muted),
    ),
    prefixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 40),
    suffixIcon: suffix,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    border: pill,
    enabledBorder: pill,
    focusedBorder: pill.copyWith(borderSide: const BorderSide(color: Ex.teal, width: 2)),
  );
}

/// One + button for several "add" actions, as the web's SpeedDial. With one action the + runs it;
/// with more, the + turns into × and small round buttons drop below it (staggered), each with its
/// tooltip on the left. A tap outside or Escape closes it. With none it shows nothing.
class SpeedDial extends StatefulWidget {
  const SpeedDial({super.key, required this.actions, this.label = 'Add', this.fab = false});
  final List<(IconData, String, VoidCallback)> actions;
  final String label;

  /// As the page's floating button: a 56 px + that opens its buttons upward, each with its label.
  final bool fab;
  @override
  State<SpeedDial> createState() => _SpeedDialState();
}

class _SpeedDialState extends State<SpeedDial> with SingleTickerProviderStateMixin {
  final _portal = OverlayPortalController();
  final _link = LayerLink();
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 220));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _toggle() {
    if (_portal.isShowing) {
      _close();
    } else {
      _portal.show();
      _c.forward(from: 0);
      setState(() {});
    }
  }

  Future<void> _close() async {
    await _c.reverse();
    if (mounted && _portal.isShowing) _portal.hide();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.actions;
    if (a.isEmpty) return const SizedBox.shrink();
    if (a.length == 1) {
      return widget.fab
          ? FabButton(icon: Icons.add, label: a.first.$2, onPressed: a.first.$3)
          : Tip(icon: Icons.add, label: a.first.$2, primary: true, onPressed: a.first.$3);
    }
    final open = _portal.isShowing;
    final up = widget.fab;
    return CompositedTransformTarget(
      link: _link,
      child: OverlayPortal(
        controller: _portal,
        overlayChildBuilder: (context) => Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(behavior: HitTestBehavior.translucent, onTap: _close),
            ),
            CompositedTransformFollower(
              link: _link,
              targetAnchor: up ? Alignment.topRight : Alignment.bottomCenter,
              followerAnchor: up ? Alignment.bottomRight : Alignment.topCenter,
              offset: up ? const Offset(-8, -12) : const Offset(0, 8),
              child: CallbackShortcuts(
                bindings: {const SingleActivator(LogicalKeyboardKey.escape): _close},
                child: Focus(
                  autofocus: true,
                  child: AnimatedBuilder(
                    animation: _c,
                    builder: (context, _) => Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: up ? CrossAxisAlignment.end : CrossAxisAlignment.center,
                      children: [
                        for (final (i, (icon, label, run)) in (up ? a.reversed : a).indexed)
                          Builder(
                            builder: (context) {
                              // Each button follows the one above it by 40 ms.
                              final start = (i * 0.18).clamp(0.0, 0.8);
                              final t = Curves.easeOutBack.transform(((_c.value - start) / (1 - start)).clamp(0.0, 1.0));
                              return Opacity(
                                opacity: t.clamp(0.0, 1.0),
                                child: Transform.translate(
                                  offset: Offset(0, (1 - t) * -12),
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: up
                                        ? Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Material(
                                                color: Ex.white,
                                                elevation: 2,
                                                shadowColor: Ex.ink.withValues(alpha: 0.2),
                                                borderRadius: BorderRadius.circular(8),
                                                child: InkWell(
                                                  borderRadius: BorderRadius.circular(8),
                                                  onTap: () {
                                                    _close();
                                                    run();
                                                  },
                                                  child: Padding(
                                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                                    child: Text(label, style: Ex.text(size: 14, weight: FontWeight.w600)),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Material(
                                                color: Ex.white,
                                                shape: const CircleBorder(side: BorderSide(color: Ex.line)),
                                                elevation: 3,
                                                shadowColor: Ex.ink.withValues(alpha: 0.25),
                                                child: InkWell(
                                                  customBorder: const CircleBorder(),
                                                  onTap: () {
                                                    _close();
                                                    run();
                                                  },
                                                  child: Semantics(
                                                    label: label,
                                                    child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 18, color: Ex.ink)),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          )
                                        : Tooltip(
                                            message: label,
                                            preferBelow: false,
                                            verticalOffset: 0,
                                            margin: const EdgeInsets.only(right: 56),
                                            child: Material(
                                              color: Ex.white,
                                              shape: const CircleBorder(side: BorderSide(color: Ex.line)),
                                              elevation: 3,
                                              shadowColor: Ex.ink.withValues(alpha: 0.25),
                                              child: InkWell(
                                                customBorder: const CircleBorder(),
                                                onTap: () {
                                                  _close();
                                                  run();
                                                },
                                                child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 18, color: Ex.ink)),
                                              ),
                                            ),
                                          ),
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, child) => Transform.rotate(angle: _c.value * math.pi / 4, child: child),
          child: up
              ? FabButton(icon: Icons.add, label: open ? 'Close' : widget.label, onPressed: _toggle)
              : Tip(icon: Icons.add, label: open ? 'Close' : widget.label, primary: true, onPressed: _toggle),
        ),
      ),
    );
  }
}

// ---------- groups (Dec 20 look: white rounded groups on a light page, as Geek's reference) ----------

/// Marks widgets inside a [Group], so rows like [LineTile] drop their own lines and corners.
class InGroup extends InheritedWidget {
  const InGroup({super.key, required super.child});
  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<InGroup>() != null;
  @override
  bool updateShouldNotify(InGroup oldWidget) => false;
}

/// Small uppercase label above a [Group].
class Caps extends StatelessWidget {
  const Caps(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 22, 6, 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            text.toUpperCase(),
            style: Ex.text(size: 13, weight: FontWeight.w600, color: Ex.muted).copyWith(letterSpacing: 0.78),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// A white rounded group of rows with thin lines between them.
class Group extends StatelessWidget {
  const Group({super.key, required this.children, this.padding});
  final List<Widget> children;
  final EdgeInsetsGeometry? padding;
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Ex.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Ex.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: InGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, c) in children.indexed) ...[if (i > 0) const Divider(height: 1, thickness: 1, color: Ex.paper2), c],
        ],
      ),
    ),
  );
}

/// One row of a [Group]: a line icon, an optional small label over the value, and what sits at the end.
class Entry extends StatelessWidget {
  const Entry({super.key, required this.icon, required this.title, this.label, this.value, this.trailing, this.onTap, this.danger = false, this.chevron});
  final IconData icon;
  final String title;

  /// Small muted text over [title] (e.g. "Name" over "Alagha").
  final String? label;

  /// Muted text at the end (e.g. a count).
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;

  /// Shows a chevron; defaults to true when the row opens something and is not [danger].
  final bool? chevron;
  @override
  Widget build(BuildContext context) {
    final fg = danger ? Ex.redInk : Ex.ink;
    final showChevron = chevron ?? (onTap != null && !danger);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        hoverColor: Ex.paper,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: label != null ? 68 : 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Icon(icon, size: 22, color: danger ? Ex.redInk : Ex.muted),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (label != null) ...[Text(label!, style: Ex.text(size: 12.5, color: Ex.muted)), const SizedBox(height: 2)],
                      Text(
                        title,
                        style: Ex.text(size: 15.5, weight: label != null ? FontWeight.w600 : FontWeight.w500, color: fg),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (value != null) ...[const SizedBox(width: 10), Text(value!, style: Ex.text(size: 15, color: Ex.muted))],
                if (trailing != null) ...[const SizedBox(width: 10), trailing!],
                if (showChevron) ...[const SizedBox(width: 8), const Icon(Icons.chevron_right, size: 18, color: Ex.faint)],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The back button everywhere (app bars, drill-downs, sheets): a white rounded square with a
/// "<" chevron, never an arrow. Same look as the customer app (Geek, Dec 21).
class BackSquare extends StatelessWidget {
  const BackSquare({super.key, this.onPressed, this.tooltip = 'Back', this.size = 40});
  final VoidCallback? onPressed;
  final String tooltip;
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: Tooltip(
      message: tooltip,
      child: Material(
        color: Ex.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(size * 0.3),
          side: const BorderSide(color: Ex.line),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(size * 0.3),
          onTap: onPressed ?? () => Navigator.of(context).maybePop(),
          child: Icon(LucideIcons.chevronLeft, size: size * 0.55, color: Ex.ink),
        ),
      ),
    ),
  );
}
