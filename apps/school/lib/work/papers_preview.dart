// Papers: the preview of the papers of a piece of work as real PDF pages (ui/pdf_preview.dart), for the whole class, one student or the marking scheme, with
// answer space or compact. From the preview a person prints or saves; nothing prints or saves by itself. A finished PDF is kept on the device under a key made
// of everything that changes the page (content/kept_papers.dart), so it opens at once the next time, also offline, and is made again only when one of those
// changed. The marking scheme is never made, kept or shown for someone who may not see the answers.

import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter/foundation.dart' show ChangeNotifier, ValueNotifier;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../content/compose.dart' show ContentMissing, Pick, Pinned;
import '../content/kept_papers.dart';
import '../content/paper_pdf.dart';
import '../content/pins.dart';
import '../content/print_papers.dart' show tellPages;
import '../content/store.dart';
import '../data/ids.dart';
import '../screens/classes_data.dart' show longDay, workById;
import '../ui/kit.dart';
import '../ui/logo.dart' show schoolLogoBytes;
import '../ui/pdf_preview.dart';
import '../ui/scope.dart';

/// What the person chose in the preview.
class PaperChoices extends ChangeNotifier {
  PaperChoices({this.scope = PaperScope.whole, this.student, this.chosen = const {}, this.space = true});
  PaperScope scope;
  String? student;

  /// Students picked on the work page before opening: the papers of these only.
  Set<String> chosen;
  bool space;

  /// "Making the papers 12 of 120", while they are made; null otherwise.
  final progress = ValueNotifier<String?>(null);

  /// True when the papers came from the device's own copy, not made now.
  final fromKept = ValueNotifier<bool>(false);
  bool leaving = false;

  void set(void Function() f) {
    f();
    notifyListeners();
  }
}

/// Opens the preview of this work's papers. [student] opens it for one student, [chosen] for the students picked.
Future<void> openPapers(BuildContext context, SchoolCtx s, WorkSpec w, {String? student, Set<String> chosen = const {}}) {
  final c = PaperChoices(scope: student != null ? PaperScope.student : PaperScope.whole, student: student, chosen: chosen);
  final name = w.title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
  return openPdfPreview(
    context,
    title: 'Papers · ${w.title}',
    file: '$name-${w.streamName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}.pdf',
    make: () => makePapers(s, w, c),
    options: (ctx) => PaperOptions(spec: w, choices: c),
  ).whenComplete(() {
    c.leaving = true;
  });
}

/// The PDF for the choices: the kept copy when nothing that changes the page has changed, else made now (and kept).
Future<Uint8List> makePapers(SchoolCtx s, WorkSpec w, PaperChoices c) async {
  try {
    return await _make(s, w, c);
  } catch (e) {
    // The preview only says the PDF could not be made: say why, in plain words.
    if (!c.leaving) toast(e is StateError ? e.message : (e.toString().contains('ContentMissing') || e is ContentMissing ? notOnDevice : 'The papers could not be made: $e'), bad: true);
    rethrow;
  }
}

Future<Uint8List> _make(SchoolCtx s, WorkSpec w, PaperChoices c) async {
  c.progress.value = null;
  final kept = KeptPapers(s.id);
  final work = workById(s.db, s.access, w.item);
  if (work == null) throw StateError('You may not open this work.');
  final scheme = c.scope == PaperScope.scheme;
  if (scheme && !mayHaveScheme(s, work)) throw StateError('You may not see the marking scheme.');
  final only = c.scope == PaperScope.student && c.student != null ? {c.student!} : (c.chosen.isNotEmpty && c.scope == PaperScope.whole ? c.chosen : null);
  final space = scheme ? true : c.space;
  final logo = await schoolLogoBytes(s.id).catchError((_) => null);
  final logoId = logo == null ? 'none' : sha256.convert(logo).toString().substring(0, 12);
  final due = w.due == null ? null : longDay(w.due!);
  final info = PaperInfo(school: s.name, title: w.title, subject: w.subjectName, item: w.item, minutes: w.minutes, due: due, logo: logo);
  final picks = classPicks(s.db, w.stream, w.streamName, item: w.item, kept: only != null).where((p) => only == null || only.contains(p.student)).toList();
  if (picks.isEmpty) throw StateError('There are no students in ${w.streamName} yet.');
  String keyFor(Map<String, List<String>> pins, Map<String, Pick> by) => paperKey(
    scope: scheme ? PaperScope.scheme : (only == null ? PaperScope.whole : PaperScope.student),
    space: space,
    school: s.name,
    logo: logoId,
    title: w.title,
    subject: w.subjectName,
    item: w.item,
    due: due,
    minutes: w.minutes,
    students: {for (final e in pins.entries) e.key: (name: by[e.key]!.name, number: by[e.key]!.number, klass: by[e.key]!.klass, questions: e.value)},
  );
  Map<String, List<String>> asText(Map<String, List<Pinned>> pins) => {for (final e in pins.entries) e.key: [for (final q in e.value) '${q.question}/${q.version}']};
  final by = {for (final p in picks) p.student: p};
  // When every paper already has its questions pinned, the key is known without fetching anything: a kept copy opens at once, also offline.
  final pinned = pinsFor(s.db, w, [for (final p in picks) p.student]);
  if (picks.every((p) => (pinned[p.student] ?? const []).isNotEmpty)) {
    final now = asText({for (final p in picks) p.student: pinned[p.student]!});
    final hit = await kept.open(keyFor(now, by));
    if (hit != null) {
      c.fromKept.value = true;
      // The school may have forgotten the page counts (the questions went to another version and back): tell it again.
      final pages = (await kept.noteOf(keyFor(now, by)))?.pages ?? const <String, int>{};
      final known = {for (final r in s.db.select('SELECT student, pages FROM picks WHERE item = ?', [bytesOf(w.item)])) hexOf(r['student']): r['pages']};
      final missing = {for (final e in pages.entries) if (known.containsKey(e.key) && known[e.key] == null) e.key: e.value};
      if (space && !scheme && missing.isNotEmpty) tellPages(s, w, missing);
      return hit;
    }
  }
  c.fromKept.value = false;
  // Not kept (or something changed): make it. Content that is not on this device and cannot be fetched is said plainly.
  final made = await papersFor(s, w, only: only, gaps: true, strict: false);
  if (made.every((p) => p.questions.isEmpty)) throw StateError('No published questions for this yet. The papers can be printed once the curriculum has some.');
  final store = contentStoreFor(s.id);
  final Uint8List bytes;
  final counts = <String, int>{};
  try {
    bytes = scheme
        ? await buildScheme(info, made, store)
        : await buildPapers(info, made, store, space: space, pagesOut: counts, cancelled: () => c.leaving, progress: (d, of) => c.progress.value = 'Making the papers: ${(d * made.length / of).floor().clamp(0, made.length)} of ${made.length}');
  } on PapersCancelled {
    throw StateError('Stopped.');
  } finally {
    c.progress.value = null;
  }
  // The questions the papers really have, as made (a question left out is not in the key and not in the note).
  final real = {for (final p in made) p.student: [for (final q in p.questions) '${q.id}/${q.version}']};
  final key = keyFor(real, {for (final p in made) p.student: by[p.student] ?? Pick(p.student, p.name, p.number, p.klass)});
  await kept.keep(KeptNote(key: key, item: w.item, scope: scheme ? PaperScope.scheme : (only == null ? PaperScope.whole : PaperScope.student), student: only?.length == 1 ? only!.first : null, space: space, made: DateTime.now().millisecondsSinceEpoch, bytes: bytes.length, pins: real, pages: counts), bytes);
  if (space && !scheme && counts.isNotEmpty) tellPages(s, w, counts);
  return bytes;
}

/// What a piece of work's questions have been through since its papers were last made: one line each, from the kept copy of the whole class's papers.
Future<List<String>> reprintReasons(SchoolCtx s, WorkSpec w) async {
  final notes = await KeptPapers(s.id).of(w.item);
  final last = notes.where((n) => n.scope == PaperScope.whole && n.space).firstOrNull ?? notes.where((n) => n.scope == PaperScope.whole).firstOrNull;
  if (last == null) return const [];
  final students = last.pins.keys.toList();
  final pins = pinsFor(s.db, w, students);
  final now = {for (final e in pins.entries) e.key: [for (final q in e.value) '${q.question}/${q.version}']};
  String name(String q) {
    final r = s.db.first('SELECT stem FROM own_questions WHERE id = ? UNION ALL SELECT stem FROM question_fixes WHERE question = ?', [bytesOf(q), bytesOf(q)]);
    return r == null ? 'A question' : '"${_short('${r['stem']}')}"';
  }

  return changedSince(last, now, name);
}

String _short(String t) => t.length <= 40 ? t : '${t.substring(0, 37)}…';

/// Beside (on a phone, above) the pages: who the papers are for, the layout, and what the papers still say about their questions.
class PaperOptions extends StatelessWidget {
  const PaperOptions({super.key, required this.spec, required this.choices});
  final WorkSpec spec;
  final PaperChoices choices;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final work = workById(s.db, s.access, spec.item);
    final scheme = work != null && mayHaveScheme(s, work);
    return ListenableBuilder(
      listenable: choices,
      builder: (context, _) {
        final picks = classPicks(s.db, spec.stream, spec.streamName, item: spec.item);
        final who = [for (final p in picks) if (p.student == choices.student) p.name].firstOrNull;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Papers for', style: Ex.text(size: 13, weight: FontWeight.w700)),
            const SizedBox(height: 8),
            Segments<PaperScope>(
              items: [
                (PaperScope.whole, choices.chosen.isNotEmpty ? 'Chosen (${choices.chosen.length})' : 'Whole class'),
                (PaperScope.student, 'One student'),
                if (scheme) (PaperScope.scheme, 'Scheme'),
              ],
              value: choices.scope,
              expand: false,
              onChanged: (v) {
                choices.set(() => choices.scope = v);
                if (v == PaperScope.student && choices.student == null && picks.isNotEmpty) choices.set(() => choices.student = picks.first.student);
                PdfPreviewScope.of(context).refresh();
              },
            ),
            if (choices.scope == PaperScope.student) ...[
              const SizedBox(height: 10),
              ExField(
                key: const Key('papersStudent'),
                label: 'Student',
                text: who ?? 'Choose a student',
                onTap: (box) async {
                  final pick = await pickOne<String>(context, title: 'Student', options: [for (final p in picks) (p.student, p.name, p.number.isEmpty ? null : 'Adm ${p.number}')]);
                  if (pick == null || !context.mounted) return;
                  choices.set(() => choices.student = pick);
                  PdfPreviewScope.of(context).refresh();
                },
              ),
            ],
            if (choices.scope != PaperScope.scheme) ...[
              const SizedBox(height: 14),
              Text('Layout', style: Ex.text(size: 13, weight: FontWeight.w700)),
              const SizedBox(height: 8),
              Segments<bool>(
                items: const [(true, 'With answer space'), (false, 'Compact')],
                value: choices.space,
                expand: false,
                onChanged: (v) {
                  choices.set(() => choices.space = v);
                  PdfPreviewScope.of(context).refresh();
                },
              ),
              const SizedBox(height: 6),
              Text(
                choices.space ? 'Answers go under each question. Scan the pages to have them marked.' : 'Only the questions, close together. Answers go in an exercise book. Not scanned.',
                style: Ex.text(size: 12.5, color: kMuted, height: 1.4),
              ),
            ] else ...[
              const SizedBox(height: 10),
              Text('The answers and marking points of every question used, for you only.', style: Ex.text(size: 12.5, color: kMuted, height: 1.4)),
            ],
            const SizedBox(height: 12),
            ValueListenableBuilder<String?>(valueListenable: choices.progress, builder: (c, v, _) => v == null ? const SizedBox.shrink() : Text(v, key: const Key('papersProgress'), style: Ex.text(size: 13, color: kMuted))),
            ValueListenableBuilder<bool>(
              valueListenable: choices.fromKept,
              builder: (c, kept, _) => kept ? Text('Opened from this device. It is made again only if the questions or the class change.', key: const Key('papersKept'), style: Ex.text(size: 12.5, color: kMuted, height: 1.4)) : const SizedBox.shrink(),
            ),
          ],
        );
      },
    );
  }
}

/// The note on the work page: the papers were made before some question changed, and why; and which questions are waiting for a choice.
class PrintAgainNote extends StatelessWidget {
  const PrintAgainNote({super.key, required this.spec});
  final WorkSpec spec;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<int>(
      tables: const {'picks', 'question_news', 'assessments', 'homeworks'},
      query: (db, s) => db.count('SELECT count(*) FROM picks WHERE item = ?', [bytesOf(spec.item)]) + db.count('SELECT count(*) FROM question_news WHERE item = ?', [bytesOf(spec.item)]) * 1000,
      builder: (context, _) => FutureBuilder<List<String>>(
        future: reprintReasons(s, spec),
        builder: (context, snap) {
          final why = snap.data ?? const [];
          if (why.isEmpty) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Note(
              'The questions changed since the papers were last made. Make them again.\n${why.take(3).join('\n')}${why.length > 3 ? '\nand ${why.length - 3} more' : ''}',
              tint: Tint.amber,
              key: const Key('printAgain'),
            ),
          );
        },
      ),
    );
  }
}
