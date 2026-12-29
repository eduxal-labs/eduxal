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
import 'checked_by_ai.dart';
import 'comments.dart';
import 'own_questions.dart';
import 'question_editor.dart';
import 'question_list.dart';
import 'store.dart';
import 'unreviewed.dart';
import 'video.dart';

/// The topics of a subject, in curriculum order.
class SyllabusPage extends StatelessWidget {
  const SyllabusPage({super.key, required this.subject, required this.name});
  final String subject;
  final String name;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    // a lesson with no version (work stands on it after Test was switched off) has nothing to show
    final rows = s.db.select('SELECT t.id, t.name, (SELECT count(*) FROM lessons l WHERE l.topic = t.id AND l.content IS NOT NULL) AS n, (SELECT count(*) FROM lessons l WHERE l.topic = t.id AND l.content IS NOT NULL AND l.unreviewed = 1) AS u FROM topics t WHERE t.subject = ? ORDER BY t.position', [
      bytesOf(subject),
    ]);
    return DrillPage(
      title: name,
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
                tag: unreviewedTag(s, ((r['u'] as int?) ?? 0) > 0),
                tagTint: Tint.amber,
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
  late final ContentStore _store = contentStoreOf(School.of(context).id);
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
    final canAdd = mayAddOwn(s, topicChain(s, widget.topic));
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
                  : const CircularProgressIndicator(strokeWidth: 2.5),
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
                  tag: contentTag(s, unreviewed: l.unreviewed, checkedByAi: l.checkedByAi),
                  tagTint: Tint.amber,
                  onTap: () => go(context, LessonPage(id: l.id, version: l.version, name: l.name)),
                ),
            ],
          );
        } else {
          final names = {for (final l in c.lessons) l.id: l.name};
          body = SchoolWatch<List<Published>>(
            tables: const {'own_questions', 'lessons'},
            query: (db, s) => questionsOf(s.db, c, widget.topic),
            builder: (context, qs) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                QuestionCards(store: _store, questions: qs, lessonNames: names, answers: staff, empty: 'No questions published for this topic yet.'),
                ArchivedQuestions(topic: widget.topic),
              ],
            ),
          );
        }
        return DrillPage(
          title: widget.name,
          subtitle: c == null ? null : '${plural(c.lessons.length, 'lesson')} · ${plural(questionsOf(s.db, c, widget.topic).length, 'question')}',
          action: _tab == 'questions' && c != null && canAdd && c.lessons.isNotEmpty ? 'Add' : null,
          onAction: () => openQuestionEditor(context, store: _store, topic: widget.topic),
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
  late final ContentStore _store = contentStoreOf(School.of(context).id);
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
                  : const CircularProgressIndicator(strokeWidth: 2.5),
            ),
          )
        else ...[
          Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _LessonBar(id: widget.id, version: widget.version),
                  LessonView(
                    lesson: l,
                    id: widget.id,
                    load: _store.media,
                    video: (context, lesson, v, poster) => ContentVideo(store: _store, lesson: lesson, media: v, poster: poster),
                  ),
                  CommentsLine(item: widget.id),
                ],
              ),
            ),
          ),
          if (!widget.embedded) _LessonQuestions(id: widget.id, store: _store),
        ],
      ];
      if (widget.embedded) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
      return DrillPage(title: l?.title ?? widget.name, children: children);
    },
  );
}

/// Above a lesson: the label "Not reviewed" (Test school), how many comments there are, and the Comment button.
class _LessonBar extends StatelessWidget {
  const _LessonBar({required this.id, required this.version});
  final String id;
  final String version;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final unreviewed = ((s.db.first('SELECT unreviewed FROM lessons WHERE id = ?', [bytesOf(id)])?['unreviewed']) as int?) == 1;
    final may = mayComment(s);
    if (!showUnreviewed(s, unreviewed) && !may && !seesCheckedByAi(s)) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [UnreviewedPill(unreviewed: unreviewed), LessonCheckedByAi(store: contentStoreOf(s.id), id: id, version: version), CommentsBadge(item: id)]),
          ),
          CommentButton(kind: 0, lesson: id, item: id, version: version),
        ],
      ),
    );
  }
}

/// The questions of this lesson, for staff: the platform's and the school's own, with Add for those who may write one.
class _LessonQuestions extends StatefulWidget {
  const _LessonQuestions({required this.id, required this.store});
  final String id;
  final ContentStore store;
  @override
  State<_LessonQuestions> createState() => _LessonQuestionsState();
}

class _LessonQuestionsState extends State<_LessonQuestions> {
  Future<TopicContent>? _content;
  String? _topic;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = School.of(context);
    final t = topicOfLesson(s, widget.id);
    if (t != null && t != _topic) {
      _topic = t;
      _content = widget.store.topic(t);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final staff = s.access.anywhere('assessments', 'create') || s.access.anywhere('homeworks', 'set') || s.access.hasClasses || mayComment(s);
    if (!staff || _content == null) return const SizedBox.shrink();
    return FutureBuilder<TopicContent>(
      future: _content,
      builder: (context, snap) {
        final c = snap.data;
        if (c == null) return const SizedBox.shrink();
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: SchoolWatch<List<Published>>(
              tables: const {'own_questions'},
              query: (db, s) => [for (final q in questionsOf(db, c, _topic!)) if (q.lesson == widget.id) q],
              builder: (context, qs) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(child: Text('Questions on this lesson', style: Ex.heading(size: 17))),
                      if (mayAddOwn(s, lessonChain(s, widget.id)))
                        OutlinedButton(key: const Key('addQuestion'), onPressed: () => openQuestionEditor(context, store: widget.store, lesson: widget.id), child: const Text('Add')),
                    ],
                  ),
                  QuestionCards(store: widget.store, questions: qs, lessonNames: const {}, answers: true, empty: 'No questions on this lesson yet.'),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
