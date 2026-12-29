// Published by AI: what the AI put in front of schools by itself (AI decides or Direct), with its reason and checks,
// and the ways to take it back: one item, a chosen set, or everything since a time. Each result is shown, item by item.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../session.dart';
import 'ai_content.dart' show AiReason;
import 'content_doc.dart' show forget;
import 'content_widgets.dart' show ToneIcon;
import 'schools_kit.dart' show FilterButton, SelectFilter;

bool get canUndoAi => session.canAny('lessons', 'publish') || session.canAny('questions', 'publish');

String _key(Json x) => '${x.s('type')}:${x.s('id')}';

/// "Undo everything since…": how far back, as a time in ms. [now] is a parameter so tests can fix it.
DateTime sinceOf(String choice, DateTime now) => switch (choice) {
  'hour' => now.subtract(const Duration(hours: 1)),
  'today' => DateTime(now.year, now.month, now.day),
  _ => now.subtract(const Duration(days: 7)),
};

class AiPublishedList extends StatefulWidget {
  const AiPublishedList({super.key, this.now});
  final DateTime Function()? now;
  @override
  State<AiPublishedList> createState() => _AiPublishedListState();
}

class _AiPublishedListState extends State<AiPublishedList> {
  String _mode = '', _state = 'live', _type = '';
  List<Json>? _items;
  String? _next;
  Object? _error;
  bool _busy = false;
  final _picked = <String>{};
  final _open = <String>{};

  DateTime get _now => (widget.now ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool more = false}) async {
    try {
      final r = await api.aiPublished(mode: _mode, state: _state, type: _type, before: more ? _next : null, limit: 30);
      if (!mounted) return;
      setState(() {
        _items = [if (more) ...?_items, ...r.list('items')];
        _next = r.s('next');
        _error = null;
        _picked.removeWhere((k) => !_items!.any((x) => _key(x) == k));
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _filter(void Function() set) {
    setState(() {
      set();
      _items = null;
      _next = null;
      _picked.clear();
    });
    _load();
  }

  bool _undoable(Json x) => x.b('live') && x['undone'] == null;

  /// Asks, takes back, then says what happened for each item.
  Future<void> _undo({List<Json>? items, int? since, required String title, required String body, required String action, required Map<String, String> names}) async {
    Json? result;
    final ok = await confirmAction(
      context,
      title: title,
      body: body,
      action: action,
      run: () async {
        setState(() => _busy = true);
        try {
          result = await api.undoAi(
            items: items == null
                ? null
                : [
                    for (final x in items) {'type': x.str('type'), 'id': x.str('id')},
                  ],
            since: since,
          );
          forget();
        } finally {
          if (mounted) setState(() => _busy = false);
        }
      },
    );
    if (!ok || result == null || !mounted) return;
    await showUndoResults(context, result!, names);
    _picked.clear();
    _items = null;
    await _load();
  }

  Map<String, String> _names(Iterable<Json> xs) => {for (final x in xs) _key(x): x.str('name')};

  Future<void> _one(Json x) => _undo(
    items: [x],
    title: 'Undo this one?',
    body:
        'This ${x.s('type')} stops being live and goes to review, so people can look at it. Schools get what was live before it again (a version people approved, or an earlier one from the AI). If nothing was live before, schools will have none until one is published.',
    action: 'Undo',
    names: _names([x]),
  );

  Future<void> _chosen() {
    final xs = (_items ?? const <Json>[]).where((x) => _picked.contains(_key(x))).toList();
    return _undo(
      items: xs,
      title: 'Undo ${plural(xs.length, 'item')}?',
      body: 'Each one stops being live and goes to review. Schools get what was live before each. You will see the result for every item.',
      action: 'Undo ${xs.length}',
      names: _names(xs),
    );
  }

  Future<void> _since() async {
    final choice = await showDialog<String>(
      context: context,
      builder: (c) => SimpleDialog(
        title: Text('Undo everything since…', style: Ex.heading(size: 18)),
        children: [
          SimpleDialogOption(key: const Key('since:hour'), onPressed: () => Navigator.of(c).pop('hour'), child: const Text('The last hour')),
          SimpleDialogOption(key: const Key('since:today'), onPressed: () => Navigator.of(c).pop('today'), child: const Text('Today, from midnight')),
          SimpleDialogOption(key: const Key('since:week'), onPressed: () => Navigator.of(c).pop('week'), child: const Text('The last 7 days')),
          SimpleDialogOption(key: const Key('since:pick'), onPressed: () => Navigator.of(c).pop('pick'), child: const Text('Pick a day…')),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    var at = sinceOf(choice, _now);
    if (choice == 'pick') {
      final d = await showDatePicker(context: context, initialDate: _now, firstDate: _now.subtract(const Duration(days: 365)), lastDate: _now);
      if (d == null || !mounted) return;
      at = d;
    }
    // The count the person confirms: every live item the AI published since then.
    final found = <Json>[];
    try {
      String? before;
      for (var i = 0; i < 50; i++) {
        final r = await api.aiPublished(state: 'live', since: at.millisecondsSinceEpoch, before: before, limit: 100);
        found.addAll(r.list('items').where(_undoable));
        before = r.s('next');
        if (before == null) break;
      }
    } catch (e) {
      toastError(e);
      return;
    }
    if (!mounted) return;
    if (found.isEmpty) {
      toast('The AI published nothing live since ${dateTime(at.millisecondsSinceEpoch)}.');
      return;
    }
    await _undo(
      since: at.millisecondsSinceEpoch,
      title: 'Undo ${plural(found.length, 'item')}?',
      body:
          '${plural(found.length, 'lesson or question', 'lessons and questions')} published by the AI since ${dateTime(at.millisecondsSinceEpoch)} will stop being live and go to review. If the AI published one more than once since then, all of them are taken back and schools get what was live before. You will see the result for every item.',
      action: 'Undo ${found.length}',
      names: _names(found),
    );
  }

  List<SelectFilter> get _filters => [
    SelectFilter(
      key: const Key('pubState'),
      label: 'Show',
      value: _state,
      options: const [('live', 'Live now'), ('undone', 'Taken back'), ('all', 'All')],
      onChanged: (v) => _filter(() => _state = v),
    ),
    SelectFilter(
      key: const Key('pubMode'),
      label: 'How',
      value: _mode,
      options: const [('', 'Any way'), ('ai', 'Checked by AI'), ('direct', 'Published without review')],
      onChanged: (v) => _filter(() => _mode = v),
    ),
    SelectFilter(
      key: const Key('pubType'),
      label: 'Kind',
      value: _type,
      options: const [('', 'Lessons and questions'), ('lesson', 'Lessons'), ('question', 'Questions')],
      onChanged: (v) => _filter(() => _type = v),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final canUndo = canUndoAi;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                'Lessons and questions the AI published to schools by itself. People did not read these first. You can take back one, several, or everything since a time.',
                style: Ex.mutedSmall,
              ),
            ),
            const SizedBox(width: 10),
            FilterButton(filters: _filters),
          ],
        ),
        const SizedBox(height: 10),
        if (canUndo) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (_picked.isNotEmpty) FilledButton(key: const Key('undoChosen'), onPressed: _busy ? null : _chosen, child: Text('Undo ${_picked.length} chosen')),
              OutlinedButton(key: const Key('undoSince'), onPressed: _busy ? null : _since, child: const Text('Undo everything since…')),
            ],
          ),
        ],
        const SizedBox(height: 10),
        if (_error != null && items == null)
          ErrorState(error: _error, retry: _load)
        else if (items == null)
          const Skeleton(rows: 3, height: 70)
        else if (items.isEmpty)
          EmptyState(
            icon: LucideIcons.sparkles,
            title: _state == 'undone' ? 'Nothing taken back' : 'Nothing published by AI',
            body: _state == 'undone' ? 'Items you take back show here.' : 'When the AI publishes by itself, the items show here.',
          )
        else ...[
          Group(children: [for (final x in items) _row(x, canUndo)]),
          if (_next != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton(key: const Key('pubMore'), onPressed: () => _load(more: true), child: const Text('Show more')),
              ),
            ),
        ],
      ],
    );
  }

  Widget _row(Json x, bool canUndo) {
    final k = _key(x);
    final open = _open.contains(k);
    final undone = x.obj('undone');
    final by = x.obj('by')?.s('name');
    final question = x.s('type') == 'question';
    final ai = x.s('mode') == 'ai';
    return Padding(
      key: Key('pub:$k'),
      padding: const EdgeInsets.fromLTRB(8, 10, 12, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (canUndo && _undoable(x))
            Checkbox(key: Key('pick:$k'), value: _picked.contains(k), onChanged: _busy ? null : (v) => setState(() => v == true ? _picked.add(k) : _picked.remove(k)))
          else
            const SizedBox(width: 12),
          Expanded(
            child: InkWell(
              onTap: () => setState(() => open ? _open.remove(k) : _open.add(k)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ToneIcon(question ? Icons.layers_outlined : Icons.menu_book_outlined, tone: question ? Tone.info : Tone.ok),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              question ? 'Question in ${x.str('name')}' : x.str('name'),
                              style: Ex.text(size: 15, weight: FontWeight.w600, height: 1.35),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (x.str('stem').isNotEmpty)
                              Text(
                                x.str('stem'),
                                style: Ex.text(size: 13, color: Ex.ink2),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            Text(x.str('path'), style: Ex.mutedSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                ToneChip(ai ? 'Checked by AI' : 'Published without review', tone: Tone.wait),
                                if (undone != null)
                                  ToneChip(undone.s('how') == 'review' ? 'Taken back, in review' : 'Taken back', tone: Tone.off)
                                else if (x.b('live'))
                                  const ToneChip('Live', tone: Tone.ok)
                                else
                                  const ToneChip('Not live now', tone: Tone.off),
                                Text('${by ?? 'The AI'} · ${ago(x.n('at'))}', style: Ex.mutedSmall),
                              ],
                            ),
                            if (open) AiReason(reason: x.s('reason'), checks: x['checks']),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (canUndo && _undoable(x))
                    Padding(
                      padding: const EdgeInsets.only(top: 8, left: 48),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton(key: Key('undo:$k'), onPressed: _busy ? null : () => _one(x), child: const Text('Undo')),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// What happened to each item: how many were undone and skipped, and for each skipped one why.
Future<void> showUndoResults(BuildContext context, Json r, Map<String, String> names) {
  final results = r.list('results');
  final undone = r.n('undone')?.toInt() ?? results.where((x) => x.s('result') == 'undone').length;
  final skipped = r.n('skipped')?.toInt() ?? results.where((x) => x.s('result') != 'undone').length;
  return showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(skipped == 0 ? 'Taken back: ${plural(undone, 'item')}' : '${n(undone)} taken back, ${n(skipped)} skipped', style: Ex.heading(size: 18)),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          key: const Key('undoResults'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final x in results)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(x.s('result') == 'undone' ? Icons.check_circle_outline : LucideIcons.circleMinus, size: 18, color: x.s('result') == 'undone' ? Ex.tealInk : Ex.amberInk),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              names['${x.s('type')}:${x.s('id')}'] ?? (x.s('type') == 'question' ? 'A question' : 'A lesson'),
                              style: Ex.text(size: 14, weight: FontWeight.w600),
                            ),
                            Text(
                              x.s('result') == 'undone' ? 'Taken back' : 'Skipped: ${x.s('message') ?? x.s('code') ?? 'not changed'}',
                              style: Ex.text(size: 13, color: x.s('result') == 'undone' ? Ex.muted : Ex.amberInk),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              if (results.isEmpty) Text('Nothing to take back.', style: Ex.mutedSmall),
            ],
          ),
        ),
      ),
      actions: [FilledButton(onPressed: () => Navigator.of(c).pop(), child: const Text('Done'))],
    ),
  );
}
