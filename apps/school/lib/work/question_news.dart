// A question was changed and this work still holds an older version. The work page says so plainly (NewsBanner); this page shows each such question, the
// version the work has beside the new one with what differs marked, and two choices: Keep the version it has, or Use the new version (the papers should then
// be printed again; papers already scanned or marked keep theirs). Until a teacher chooses, nothing changes. The choice is kept with who made it and when, and
// can be changed until the work is finished.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../content/corrections.dart';
import '../content/question_diff.dart';
import '../content/store.dart';
import '../data/ids.dart';
import '../screens/classes_data.dart' show longDay, workById;
import '../ui/kit.dart';
import '../ui/scope.dart';

/// How many questions of this work wait for a choice.
int askedAbout(dynamic db, String item) => db.count('SELECT count(*) FROM question_news WHERE item = ? AND state = 0', [bytesOf(item)]) as int;

/// May this person choose the version for this work?
bool mayChoose(SchoolCtx s, String item) {
  final w = workById(s.db, s.access, item);
  return w != null && s.access.can('question_news', 'choose', w.chain);
}

/// On the work page: the questions that were changed, and the way to the choice. Nothing at all when nothing is waiting or the person may not choose.
class NewsBanner extends StatelessWidget {
  const NewsBanner({super.key, required this.item});
  final String item;
  @override
  Widget build(BuildContext context) => SchoolWatch<List<News>>(
    tables: const {'question_news', 'assessments', 'homeworks'},
    query: (db, s) => mayChoose(s, item) ? newsFor(db, item).where((n) => n.asks).toList() : const [],
    builder: (context, asks) {
      if (asks.isEmpty) return const SizedBox.shrink();
      final s = School.of(context);
      final st = s.db.first('SELECT stem FROM own_questions WHERE id = ? UNION ALL SELECT stem FROM question_fixes WHERE question = ?', [bytesOf(asks.first.question), bytesOf(asks.first.question)]);
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Note(
              asks.length == 1 ? 'A question of this work was changed${st == null ? '' : ': "${_short('${st['stem']}')}"'}. The papers keep the version they have until you choose.' : '${asks.length} questions of this work were changed. The papers keep the version they have until you choose.',
              tint: Tint.amber,
              key: const Key('newsNote'),
            ),
            const SizedBox(height: 8),
            FilledButton(
              key: const Key('chooseVersion'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: () => go(context, QuestionNewsPage(item: item)),
              child: Text(asks.length == 1 ? 'See the change and choose' : 'See the changes and choose'),
            ),
          ],
        ),
      );
    },
  );
}

String _short(String t) {
  final x = t.replaceAll(RegExp(r'\s+'), ' ').trim().replaceAll(RegExp(r'[.:;,]+$'), '');
  return x.length <= 60 ? x : '${x.substring(0, 57)}…';
}

class QuestionNewsPage extends StatelessWidget {
  const QuestionNewsPage({super.key, required this.item});
  final String item;
  @override
  Widget build(BuildContext context) => SchoolWatch<(List<News>, String?)>(
    tables: const {'question_news', 'assessments', 'homeworks', 'picks', 'sheets', 'results'},
    query: (db, s) => (newsFor(db, item), workById(db, s.access, item)?.title),
    builder: (context, v) {
      final (news, title) = v;
      final s = School.of(context);
      if (title == null || !mayChoose(s, item)) {
        return const DrillPage(title: 'Changed questions', children: [SizedBox(height: 16), Note('This is not work you can choose for.', tint: Tint.muted)]);
      }
      final closed = workClosed(s.db, item);
      final counts = paperCounts(s.db, item);
      return DrillPage(
        title: 'Changed questions',
        subtitle: title,
        children: [
          const SizedBox(height: 12),
          if (closed) const Note('This work is finished, so its questions can no longer be changed.', tint: Tint.muted),
          if (news.isEmpty) const Note('No question of this work was changed.', tint: Tint.muted),
          for (final n in news) NewsCard(key: Key('news-${n.question}-${n.old}-${n.version}'), news: n, counts: counts, closed: closed),
        ],
      );
    },
  );
}

class NewsCard extends StatefulWidget {
  const NewsCard({super.key, required this.news, required this.counts, required this.closed});
  final News news;
  final ({int printed, int scanned, int total}) counts;
  final bool closed;
  @override
  State<NewsCard> createState() => _NewsCardState();
}

class _NewsCardState extends State<NewsCard> {
  late final Future<(Body?, Body?)> _bodies = _load();

  Future<(Body?, Body?)> _load() async {
    final store = contentStoreFor(School.of(context).id);
    Future<Body?> one(String v) async {
      try {
        return copyBody(await store.raw('questions', widget.news.question, v));
      } catch (_) {
        return null;
      }
    }

    return (await one(widget.news.old), await one(widget.news.version));
  }

  void _choose(int choice) {
    final s = School.of(context);
    final why = chooseVersion(s, widget.news, choice);
    if (why != null) return toast(why, bad: true);
    final c = widget.counts;
    done(
      choice == 2
          ? 'The new version is used. Make the papers again${c.printed > 0 ? ' (${plural(c.printed, 'paper')} already printed or scanned)' : ''}.'
          : 'The papers keep the version they have.',
      offline: !s.sync.online,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final n = widget.news, c = widget.counts;
    final who = s.db.value('SELECT name FROM users WHERE id = ?', [n.who == null ? null : bytesOf(n.who!)]) as String?;
    final made = historyOf(s.db, n.question).where((h) => h.version == n.version).firstOrNull;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE3E6EE))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (made != null) Text('${changesWords(made.changes)} by ${made.who}, ${longDay(made.at)}.', style: Ex.text(size: 13, color: kMuted, height: 1.4)),
          const SizedBox(height: 10),
          FutureBuilder<(Body?, Body?)>(
            future: _bodies,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(20), child: Center(child: ExSpinner()));
              final (old, now) = snap.data ?? (null, null);
              if (now == null) return const Note('This question is not on this device yet. Connect to the internet once and open this again.', tint: Tint.amber);
              return DiffView(old: old, now: now);
            },
          ),
          const SizedBox(height: 14),
          if (n.asks) ...[
            Note(
              c.printed == 0
                  ? 'If you use the new version, the papers should be printed again. None are printed yet.'
                  : 'If you use the new version, the papers should be printed again. ${plural(c.printed, 'paper')} ${c.printed == 1 ? 'is' : 'are'} printed or scanned already; those with a page scanned or a mark keep their version.',
              tint: Tint.muted,
            ),
            const SizedBox(height: 10),
            FilledButton(key: Key('use-${n.question}'), style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: widget.closed ? null : () => _choose(2), child: const Text('Use the new version')),
            const SizedBox(height: 8),
            OutlinedButton(key: Key('keep-${n.question}'), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: widget.closed ? null : () => _choose(1), child: const Text('Keep the version it has')),
          ] else ...[
            Note(
              n.state == 2
                  ? 'The new version is used${who == null ? '' : ' (chosen by $who${n.at == null ? '' : ', ${longDay(n.at!)}'})'}. ${c.printed > 0 ? 'Print the papers again. ' : ''}Papers with a page scanned or a mark keep the version they have.'
                  : 'The papers keep the version they have${who == null ? '' : ' (chosen by $who${n.at == null ? '' : ', ${longDay(n.at!)}'})'}.',
              tint: Tint.teal,
              key: Key('chosen-${n.question}'),
            ),
            if (!widget.closed) ...[
              const SizedBox(height: 8),
              OutlinedButton(
                key: Key('change-${n.question}'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                onPressed: () => _choose(n.state == 2 ? 1 : 2),
                child: Text(n.state == 2 ? 'Keep the version it had' : 'Use the new version instead'),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// The version a work has and the new one, side by side, with what differs marked. What is the same is shown once, quietly.
class DiffView extends StatelessWidget {
  const DiffView({super.key, required this.old, required this.now});
  final Body? old;
  final Body now;
  @override
  Widget build(BuildContext context) {
    final rows = diffBodies(old, now);
    final changed = rows.where((r) => r.changed).length;
    return LayoutBuilder(
      builder: (context, box) {
        // Two columns when there is room for both to be read; one above the other on a small phone or with large text.
        final side = box.maxWidth >= 340 && MediaQuery.textScalerOf(context).scale(14) <= 21;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (changed == 0) Text('The words and marks are the same; only the version differs.', style: Ex.text(size: 13, color: kMuted)),
            if (side && changed > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Expanded(child: Text('The version it has', style: Ex.text(size: 12, weight: FontWeight.w700, color: Ex.redInk))),
                    const SizedBox(width: 8),
                    Expanded(child: Text('The new version', style: Ex.text(size: 12, weight: FontWeight.w700, color: Ex.teal))),
                  ],
                ),
              ),
            for (final r in rows) _row(r, side),
          ],
        );
      },
    );
  }

  Widget _cell(String? text, Color tint, {String? tag}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(8)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (tag != null) Text(tag, style: Ex.text(size: 11.5, weight: FontWeight.w700, color: kMuted)),
        Text(text == null || text.isEmpty ? '—' : text, style: Ex.text(size: 13.5, height: 1.4)),
      ],
    ),
  );

  Widget _row(DiffRow r, bool side) {
    final head = Padding(padding: const EdgeInsets.only(top: 8, bottom: 3), child: Text(r.label, style: Ex.text(size: 12, weight: FontWeight.w700, color: kMuted)));
    if (!r.changed) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [head, Text(r.now == null || r.now!.isEmpty ? '—' : r.now!, style: Ex.text(size: 13.5, color: kMuted, height: 1.4))]);
    }
    const was = Color(0xFFFBE9E7), is_ = Color(0xFFE3F4EF);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        head,
        if (side)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: _cell(r.old, was)), const SizedBox(width: 8), Expanded(child: _cell(r.now, is_))])
        else ...[_cell(r.old, was, tag: 'The version it has'), const SizedBox(height: 4), _cell(r.now, is_, tag: 'The new version')],
      ],
    );
  }
}
