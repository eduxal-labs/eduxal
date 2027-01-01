// Lessons and questions in the app: a subject's topics (SyllabusPage), a topic's published lessons
// and questions as tabs (TopicPage), and one lesson to read (LessonPage). Everything opened once
// stays on the device for offline use. People who work at the school see answers and rubric
// points; guardians get questions without them (the school worker leaves them out).

import '../ui/network.dart' show RetryWhenOnline;
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'package:eduxal_core/content.dart';
import 'store.dart';
import 'video.dart';
import '../work/question_tools.dart';

/// The topics of a subject, in curriculum order.
class SyllabusPage extends StatelessWidget {
  const SyllabusPage({super.key, required this.subject, required this.name});
  final String subject;
  final String name;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final rows = s.db.select('SELECT t.id, t.name, (SELECT count(*) FROM lessons l WHERE l.topic = t.id) AS n FROM topics t WHERE t.subject = ? ORDER BY t.position', [
      bytesOf(subject),
    ]);
    return DrillPage(
      title: name, named: true,
      subtitle: plural(rows.length, 'topic'),
      children: [
        Group(
          title: 'Topics',
          top: 12,
          empty: 'No topics for $name on this device yet.',
          children: [
            for (final (i, r) in rows.indexed)
              Item(
                icon: LucideIcons.bookOpen,
                leading: Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: Tint.teal.bg, borderRadius: BorderRadius.circular(10)),
                  child: Text(
                    '${i + 1}',
                    style: Ex.text(size: 13.5, weight: FontWeight.w700, color: Tint.teal.fg),
                  ),
                ),
                title: (r['name'] as String?) ?? '',
                meta: plural((r['n'] as int?) ?? 0, 'lesson'),
                onTap: () => go(context, TopicPage(topic: hexOf(r['id']), name: (r['name'] as String?) ?? '')),
              ),
          ],
        ),
      ],
    );
  }
}

/// A topic's published lessons and questions, as two tabs.
class TopicPage extends StatefulWidget {
  const TopicPage({super.key, required this.topic, required this.name, this.tab = 'lessons'});
  final String topic;
  final String name;
  final String tab;
  @override
  State<TopicPage> createState() => _TopicPageState();
}

class _TopicPageState extends State<TopicPage> with RetryWhenOnline {
  late final ContentStore _store = ContentStore(School.of(context).id);
  late Future<TopicContent> _content = _store.topic(widget.topic);
  bool _failed = false;

  @override
  void whenBackOnline() {
    if (_failed) setState(() => (_failed = false, _content = _store.topic(widget.topic)));
  }

  late String _tab = widget.tab;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final staff = s.access.anywhere('assessments', 'create') || s.access.anywhere('homeworks', 'set') || s.access.hasClasses;
    return FutureBuilder<TopicContent>(
      future: _content,
      builder: (context, snap) {
        final c = snap.data;
        _failed = snap.hasError;
        Widget body;
        if (c == null) {
          body = Padding(
            padding: const EdgeInsets.only(top: 40),
            child: Center(
              child: snap.hasError
                  ? Column(
                      children: [
                        Text(
                          'This topic is not on this device yet. Connect to the internet to get it.',
                          textAlign: TextAlign.center,
                          style: Ex.text(size: 14, color: kMuted),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(onPressed: () => setState(() => _content = _store.topic(widget.topic)), child: const Text('Retry')),
                      ],
                    )
                  : const ExSpinner(strokeWidth: 2.5),
            ),
          );
        } else if (_tab == 'lessons') {
          body = Group(
            title: plural(c.lessons.length, 'lesson'),
            top: 16,
            empty: 'No lessons published for this topic yet.',
            children: [
              for (final l in c.lessons)
                Item(
                  icon: LucideIcons.bookOpenText,
                  title: l.name,
                  onTap: () => go(context, LessonPage(id: l.id, version: l.version, name: l.name)),
                ),
            ],
          );
        } else {
          final names = {for (final l in c.lessons) l.id: l.name};
          body = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (c.questions.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 16),
                  child: Note('No questions published for this topic yet.', tint: Tint.muted),
                ),
              for (final (i, q) in c.questions.indexed) _QuestionCard(store: _store, p: q, number: i + 1, lessonName: names[q.lesson], answers: staff),
            ],
          );
        }
        return DrillPage(
          title: widget.name, named: true,
          subtitle: c == null ? null : '${plural(c.lessons.length, 'lesson')} · ${plural(c.questions.length, 'question')}',
          children: [
            const SizedBox(height: 8),
            Segments<String>(items: [('lessons', 'Lessons'), ('questions', 'Questions')], value: _tab, onChanged: (v) => setState(() => _tab = v)),
            TabBody(id: _tab, child: body),
          ],
        );
      },
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({required this.store, required this.p, required this.number, this.lessonName, required this.answers});
  final ContentStore store;
  final Published p;
  final int number;
  final String? lessonName;
  final bool answers;
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(maxWidth: 760),
    margin: const EdgeInsets.only(top: 14),
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
    decoration: BoxDecoration(
      color: Ex.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: kCardBorder),
    ),
    child: FutureBuilder<Question>(
      future: store.question(p.id, p.version),
      builder: (context, snap) {
        final q = snap.data;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'QUESTION $number',
                  style: Ex.text(size: 12, weight: FontWeight.w700, color: kMuted).copyWith(letterSpacing: 0.6),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    lessonName == null ? '' : '· $lessonName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Ex.text(size: 12, color: kMuted),
                  ),
                ),
                Pill(const ['Easy', 'Medium', 'Hard'][p.difficulty.clamp(0, 2)], tint: const [Tint.teal, Tint.ink, Tint.amber][p.difficulty.clamp(0, 2)]),
                if (answers && p.lesson != null) ...[const SizedBox(width: 8), QuestionTools(question: p.id, lesson: p.lesson, version: p.version, published: p)],
              ],
            ),
            const SizedBox(height: 10),
            if (q == null)
              snap.hasError ? Text('Not on this device yet.', style: Ex.text(size: 14, color: kMuted)) : const ExBar(minHeight: 2)
            else
              QuestionView(q: q, lesson: p.lesson, load: store.media, answers: answers),
          ],
        );
      },
    ),
  );
}

/// One lesson to read; it is kept on the device (with its pictures and videos) once opened.
class LessonPage extends StatefulWidget {
  const LessonPage({super.key, required this.id, required this.version, required this.name, this.embedded = false});
  final String id;
  final String version;
  final String name;

  /// Only the lesson, for a tab inside another page (no app bar of its own).
  final bool embedded;
  @override
  State<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends State<LessonPage> with RetryWhenOnline {
  late final ContentStore _store = ContentStore(School.of(context).id);
  late Future<Lesson> _lesson = _get();
  bool _failed = false;

  Future<Lesson> _get() => _store.lesson(widget.id, widget.version).then((l) {
    // pictures and videos too, so the lesson opens offline next time
    _store.keep(widget.id, widget.version).ignore();
    return l;
  });

  @override
  void whenBackOnline() {
    if (_failed) setState(() => (_failed = false, _lesson = _get()));
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Lesson>(
    future: _lesson,
    builder: (context, snap) {
      final l = snap.data;
      _failed = snap.hasError;
      final children = <Widget>[
        if (l == null)
          Padding(
            padding: const EdgeInsets.only(top: 40),
            child: Center(
              child: snap.hasError
                  ? Text(
                      'This lesson is not on this device yet. Connect to the internet to get it.',
                      textAlign: TextAlign.center,
                      style: Ex.text(size: 14, color: kMuted),
                    )
                  : const ExSpinner(strokeWidth: 2.5),
            ),
          )
        else
          Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: LessonView(
                lesson: l,
                id: widget.id,
                load: _store.media,
                video: (context, lesson, v, poster) => ContentVideo(store: _store, lesson: lesson, media: v, poster: poster),
              ),
            ),
          ),
      ];
      if (widget.embedded) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
      return DrillPage(title: l?.title ?? widget.name, named: true, children: children);
    },
  );
}
