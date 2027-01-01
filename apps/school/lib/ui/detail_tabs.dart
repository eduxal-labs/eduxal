// The shape of a page about one person or thing, shared by the student's page and the page of a teacher, a member of staff or a guardian:
// picture, name and what they are; the actions as icons with a word (the most used first, the rest under More); then tabs. The tabs are words
// when they fit and icons when they do not (each with its name as a tooltip and for screen readers, and the open tab's name shown under them).
// Each tab's content is built only when it is open.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:url_launcher/url_launcher.dart';

import '../screens/class_board.dart' show ClassScroll;
import 'kit.dart';

typedef DetailTabDef = ({String key, String label, IconData icon});

/// The tabs as words; where the words do not fit, as icons. [name] names the bar in keys and tests ("student" gives `student-tabs-icons`).
class DetailTabBar extends StatefulWidget {
  const DetailTabBar({super.key, required this.tabs, required this.value, required this.onChanged, this.name = 'detail'});
  final List<DetailTabDef> tabs;
  final String value;
  final ValueChanged<String> onChanged;
  final String name;

  @override
  State<DetailTabBar> createState() => _DetailTabBarState();

  /// Whether the words of [tabs] fit in [room] at this text size.
  static bool wordsFit(BuildContext context, List<DetailTabDef> tabs, double room) => _fits(context, tabs, room);
}

bool _fits(BuildContext context, List<DetailTabDef> tabs, double room) {
  final scaler = MediaQuery.textScalerOf(context);
  final style = Ex.text(size: 13, weight: FontWeight.w600);
  var total = 8.0;
  for (final t in tabs) {
    total += (TextPainter(text: TextSpan(text: t.label, style: style), textDirection: TextDirection.ltr, textScaler: scaler, maxLines: 1)..layout()).width + 24;
  }
  return total <= room;
}

class _DetailTabBarState extends State<DetailTabBar> {
  final _open = GlobalKey();
  String get value => widget.value;
  ValueChanged<String> get onChanged => widget.onChanged;
  List<DetailTabDef> get tabs => widget.tabs;

  @override
  void didUpdateWidget(DetailTabBar old) {
    super.didUpdateWidget(old);
    // the open icon stays in view when the row scrolls sideways
    if (old.value != widget.value) WidgetsBinding.instance.addPostFrameCallback((_) => _open.currentContext == null ? null : Scrollable.ensureVisible(_open.currentContext!, duration: const Duration(milliseconds: 200), alignment: 0.5));
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      if (_fits(context, tabs, box.maxWidth)) {
        return Segments<String>(items: [for (final t in tabs) (t.key, t.label)], value: value, onChanged: onChanged);
      }
      const cell = 44.0;
      final need = cell * tabs.length + 8;
      final track = Container(
        key: Key('${widget.name}-tabs-icons'),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: const Color(0xFFEBEDF1), borderRadius: BorderRadius.circular(Rad.button)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final t in tabs)
              Semantics(
                key: t.key == value ? _open : null,
                button: true,
                selected: t.key == value,
                label: t.label,
                excludeSemantics: true,
                child: ExHint(
                  message: t.label,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(Rad.button - 3),
                    onTap: () => onChanged(t.key),
                    child: Container(
                      width: box.maxWidth.isFinite && need <= box.maxWidth ? (box.maxWidth - 8) / tabs.length : cell,
                      height: cell,
                      decoration: t.key == value ? BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(Rad.button - 3), border: Border.all(color: Ex.line3)) : null,
                      child: Icon(t.icon, size: 20, color: t.key == value ? Ex.ink : kMuted),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
      if (box.maxWidth.isFinite && need <= box.maxWidth) return track;
      return Align(alignment: Alignment.centerLeft, child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: track));
    },
  );
}

/// Round the body of a tab: a narrow column on wide screens (the first tab, the overview, uses the room), and (when the bar shows icons only)
/// the open tab's name at the top.
class DetailTabFrame extends StatelessWidget {
  const DetailTabFrame({super.key, required this.tabs, required this.tab, required this.child});
  final List<DetailTabDef> tabs;
  final String tab;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return LayoutBuilder(
      builder: (context, box) {
        final icons = !DetailTabBar.wordsFit(context, tabs, box.maxWidth);
        final name = tabs.firstWhere((t) => t.key == tab, orElse: () => tabs.first).label;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (icons) Padding(padding: const EdgeInsets.only(top: 6, bottom: 2, left: 4), child: Semantics(header: true, child: Text(name, style: Ex.heading(size: 17)))),
            if (wide && tab != tabs.first.key) Align(alignment: Alignment.topLeft, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 920), child: child)) else child,
          ],
        );
      },
    );
  }
}

/// The whole page: the picture and name ([hero]), the [actions], the tabs and the open tab's [body]. Phones put [kind] ("Student", "Person") in the
/// bar at the top; wide screens have a back button instead.
class TabbedDetail extends StatelessWidget {
  const TabbedDetail({super.key, required this.kind, required this.name, required this.hero, required this.actions, required this.tabs, required this.tab, required this.onTab, required this.body});
  final String kind;

  /// Names the tab bar (keys and tests): "student", "person".
  final String name;
  final Widget hero;
  final List<Tip> actions;
  final List<DetailTabDef> tabs;
  final String tab;
  final ValueChanged<String> onTab;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final top = <Widget>[
      if (wide) ...[const Align(alignment: Alignment.centerLeft, child: BackSquare()), const SizedBox(height: 14)],
      hero,
      DetailActions(actions, keep: wide ? 6 : 4),
      const SizedBox(height: 4),
    ];
    final content = ClassScroll(
      top: top,
      tabs: DetailTabBar(tabs: tabs, name: name, value: tab, onChanged: onTab),
      tabsExtent: wide ? 56 : 64,
      body: TabBody(id: tab, child: Padding(padding: const EdgeInsets.only(top: 6), child: DetailTabFrame(tabs: tabs, tab: tab, child: body))),
    );
    if (wide) return Scaffold(body: content);
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 68,
        leading: Navigator.of(context).canPop() ? const Padding(padding: EdgeInsets.only(left: 14), child: Center(child: BackSquare())) : null,
        title: Text(kind, style: Ex.heading(size: 17)),
      ),
      body: content,
    );
  }
}

/// Asks, then opens the phone app to call (calls are not made through Eduxal).
Future<void> callPerson(BuildContext context, String name, String phone) async {
  final ok = await confirm(context, title: 'Call $name?', body: '$phone\n\nThis opens your phone app. Calls are not made through Eduxal.', yes: 'Call');
  if (ok) await launchUrl(Uri.parse('tel:${phone.replaceAll(' ', '')}'));
}
