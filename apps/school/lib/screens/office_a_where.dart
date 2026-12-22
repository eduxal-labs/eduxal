// Where a role's line applies: the "only where" picker and the row guard ("which records").
// The picker offers the catalogue's ready-made conditions (catalogue.conditions, which the default
// roles use) and the open builder, which reads as a sentence: "Only where I am [guardian ▾] of a
// [student ▾]", then "through [its student ▾]" when there is more than one way there. Its choices
// come from GET /schools/catalogue/wheres/{resource} (data/wheres.dart), kept on the device so it
// works offline once fetched; the chosen route is sent as permissions.add `path`.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../api.dart';
import '../data/catalogue.dart';
import '../data/wheres.dart';
import '../env.dart';
import '../session.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office_a_common.dart';

/// A line's limits: one "only where" condition (a ready-made `relation` or an open `path`, never
/// both) and an optional row `guard`.
typedef Limits = ({int? relation, String? path, int? guard});

var _wired = false;

/// Points the wheres store at the user file and the System API (once).
void _wire() {
  if (_wired) return;
  _wired = true;
  Wheres.configure(read: (k) => session.user.get(k), write: (k, v) => session.user.put(k, v), fetch: (t) => api.wheres(t), demo: demoMode);
}

/// The builder's choices for `res`, as far as they are known on the device: the fetched answer,
/// or (never fetched) the relationships about the resource itself, which need no route.
List<Where> _offline(Catalogue cat, ResourceDef res) => [
  for (final r in cat.relationships.values)
    if (r.ofName == res.table) Where(r.key, r.name, r.of, r.ofName, r.label, [WhereRoute('@${r.key}', r.label, 0)]),
];

/// Asks where a line applies. `relation`/`path`/`guard` are its current limits; `prefer` (a
/// relationship key) starts the builder on that relationship's nearest way from `res` when
/// nothing else is set. Answers null when closed.
Future<Limits?> pickLimits(
  BuildContext context, {
  required ResourceDef res,
  required String title,
  int? relation,
  String? path,
  int? guard,
  String? prefer,
  String button = 'Save',
}) {
  _wire();
  final s = School.of(context);
  final st = _Pick(relation, path, guard);
  final future = Wheres.load(res.table, online: s.sync.online);
  return openSheet<Limits>(
    context,
    title: title,
    action: button,
    onAction: (c) async => (relation: st.path == null ? st.relation : null, path: st.path, guard: st.guard),
    builder: (c) => _LimitsBody(res: res, st: st, future: future, initial: Wheres.stored(res.table), prefer: prefer),
  );
}

class _Pick {
  _Pick(this.relation, this.path, this.guard);
  int? relation;
  String? path;
  int? guard;
}

class _LimitsBody extends StatefulWidget {
  const _LimitsBody({required this.res, required this.st, required this.future, required this.initial, this.prefer});
  final ResourceDef res;
  final String? prefer;
  final _Pick st;
  final Future<List<Where>?> future;
  final List<Where>? initial;
  @override
  State<_LimitsBody> createState() => _LimitsBodyState();
}

class _LimitsBodyState extends State<_LimitsBody> {
  late List<Where>? wheres = widget.initial;
  late bool loading = widget.initial == null;

  /// The builder's last choice, kept while another condition is picked.
  String? draft;

  @override
  void initState() {
    super.initState();
    draft = widget.st.path;
    _prefer(wheres ?? _offline(Catalogue.current!, widget.res));
    widget.future.then((w) {
      if (!mounted) return;
      setState(() {
        wheres = w ?? wheres;
        loading = false;
      });
      if (w != null) setState(() => _prefer(w));
    });
  }

  /// Starts on the preferred relationship (the one the role's other lines use), if reachable.
  void _prefer(List<Where> list) {
    final key = widget.prefer;
    if (key == null || st.path != null || st.relation != null) return;
    final w = list.where((w) => w.relationship == key).firstOrNull;
    if (w != null) st.path = draft = w.routes.first.path;
  }

  _Pick get st => widget.st;

  Widget _head(String t, String sub) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t, style: Ex.text(size: 14.5, weight: FontWeight.w600)),
        Text(sub, style: Ex.text(size: 12.5, color: kMuted)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final cat = Catalogue.current!;
    final fetched = wheres != null;
    final list = [...?wheres];
    if (!fetched) list.addAll(_offline(cat, widget.res));
    // A line set elsewhere with a route this list does not have keeps it as a choice.
    for (final p in {?st.path, ?draft}) {
      final key = Paths.relationship(p);
      final i = list.indexWhere((w) => w.relationship == key);
      if (i >= 0 && list[i].routes.every((r) => r.path != p)) {
        final w = list[i];
        list[i] = Where(w.relationship, w.name, w.of, w.ofName, w.label, [...w.routes, WhereRoute(p, '', Paths.links(p))]);
      } else if (i < 0) {
        final r = cat.relationships[key];
        list.add(Where(key, r?.name ?? 'linked', r?.of ?? -1, r?.ofName ?? '', r?.label ?? '', [WhereRoute(p, '', Paths.links(p))]));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _head('Only where', 'Leave it on "Anywhere" to allow it wherever the role is held.'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(label: const Text('Anywhere'), selected: st.relation == null && st.path == null, onSelected: (_) => setState(() => st..relation = null..path = null)),
            for (final e in cat.conditions.values)
              ChoiceChip(label: Text(cap(e.label)), selected: st.path == null && st.relation == e.relation, onSelected: (_) => setState(() => st..relation = e.relation..path = null)),
          ],
        ),
        const SizedBox(height: 12),
        if (list.isNotEmpty)
          _Builder(
            wheres: list,
            path: st.path ?? draft,
            on: st.path != null,
            onChanged: (p) => setState(() {
              st.path = draft = p;
              st.relation = null;
            }),
          ),
        if (loading)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(
              children: [
                const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                const SizedBox(width: 10),
                Text('Looking up more conditions…', style: Ex.text(size: 12.5, color: kMuted)),
              ],
            ),
          )
        else if (!fetched)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: const Note(
              'More "only where I am …" conditions show here once this device has been online. The ones above work offline.',
              tint: Tint.muted,
              icon: Icons.cloud_off,
            ),
          ),
        const SizedBox(height: 12),
        _head('Which records', 'Optionally narrow it to single records.'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(label: const Text('All of them'), selected: st.guard == null, onSelected: (_) => setState(() => st.guard = null)),
            for (final x in cat.guards) ChoiceChip(label: Text(cap(cat.guardWords(x))), selected: st.guard == x, onSelected: (_) => setState(() => st.guard = x)),
          ],
        ),
      ],
    );
  }
}

/// The open condition as a sentence: "Only where I am [guardian ▾] of a [student ▾]", then
/// "Through [its student ▾]" when there are several ways there. Tapping it (or any menu) picks it.
class _Builder extends StatelessWidget {
  const _Builder({required this.wheres, required this.path, required this.on, required this.onChanged});
  final List<Where> wheres;
  final String? path;
  final bool on;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final cat = Catalogue.current!;
    // The resources relationships are about, in the order they come (nearest first).
    final abouts = <String>[];
    for (final w in wheres) {
      if (!abouts.contains(w.ofName)) abouts.add(w.ofName);
    }
    final cur = path == null ? null : wheres.where((w) => w.relationship == Paths.relationship(path!)).firstOrNull;
    final where = cur ?? wheres.first;
    final route = path != null && cur != null ? path! : where.routes.first.path;
    final ofThat = [for (final w in wheres) if (w.ofName == where.ofName) w];
    final noun = nounOf(where.ofName);

    Widget menu<T>(T value, List<(T, String)> items, ValueChanged<T> pick, {bool wide = false}) => DropdownButtonHideUnderline(
      child: Container(
        padding: const EdgeInsets.only(left: 10, right: 2),
        decoration: BoxDecoration(
          color: on ? Colors.white : Ex.paper2,
          border: Border.all(color: on ? Ex.tealInk : Ex.line),
          borderRadius: BorderRadius.circular(10),
        ),
        child: DropdownButton<T>(
          value: value,
          isDense: true,
          isExpanded: wide,
          borderRadius: BorderRadius.circular(12),
          style: Ex.text(size: 14.5, weight: FontWeight.w600, color: Ex.ink),
          icon: const Icon(Icons.arrow_drop_down, size: 20),
          items: [
            for (final (v, l) in items) DropdownMenuItem(value: v, child: Text(l, maxLines: wide ? 2 : 1, overflow: TextOverflow.ellipsis)),
          ],
          selectedItemBuilder: wide ? (c) => [for (final (_, l) in items) Align(alignment: Alignment.centerLeft, child: Text(l, maxLines: 1, overflow: TextOverflow.ellipsis))] : null,
          onChanged: (v) {
            if (v != null) pick(v);
          },
        ),
      ),
    );

    final words = Ex.text(size: 14.5, color: on ? Ex.ink : kBody);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => onChanged(route),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        decoration: BoxDecoration(
          color: on ? Ex.tealSoft : null,
          border: Border.all(color: on ? Ex.tealInk : kCardBorder),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(on ? Icons.radio_button_checked : Icons.radio_button_unchecked, size: 18, color: on ? Ex.tealInk : kMuted),
                const SizedBox(width: 8),
                Expanded(child: Text('Or set your own', style: Ex.text(size: 12.5, color: kMuted, weight: FontWeight.w600))),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Only where I am', style: words),
                menu<String>(where.relationship, [for (final w in ofThat) (w.relationship, w.name)], (k) => onChanged(wheres.firstWhere((w) => w.relationship == k).routes.first.path)),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('of ${articleFor(noun)}', style: words),
                    const SizedBox(width: 6),
                    menu<String>(where.ofName, [for (final a in abouts) (a, nounOf(a))], (a) {
                      // Keep the same kind of relationship when the new resource has it.
                      final same = wheres.where((w) => w.ofName == a && w.name == where.name).firstOrNull;
                      onChanged((same ?? wheres.firstWhere((w) => w.ofName == a)).routes.first.path);
                    }),
                  ],
                ),
              ],
            ),
            if (where.routes.length > 1) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Text('Through', style: words),
                  const SizedBox(width: 6),
                  Expanded(child: menu<String>(route, [for (final r in where.routes) (r.path, routeLabel(r.path, noun))], onChanged, wide: true)),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Text('Holders get it ${cat.pathWords(route)}.', style: Ex.text(size: 12.5, color: kMuted)),
          ],
        ),
      ),
    );
  }
}

/// A route as a menu entry: "its student", or "the student itself" when there is no way to go.
String routeLabel(String path, String noun) => Paths.links(path) == 0 ? 'the $noun itself' : routeWords(path);
