// What the Console keeps for offline use, and which changes touch which answers.
// Kept: lists and records pages read (schools, people, staff, departments, roles, curriculum tree, countries,
// tickets, billing, reviews and AI run lists, testimonials, hiring). NOT kept by default: lessons, notes, questions,
// images, videos and files (content), CVs, sessions, holds, AI run results. Content is kept only by
// "Save lessons offline" in Profile.

import 'package:eduxal_core/eduxal_core.dart';

final _hex = RegExp(r'^[0-9a-fA-F]{24}$');

List<String> _segs(String path) => path.split('/').where((s) => s.isNotEmpty).toList();

/// Lesson, question and media content: only kept when "Save lessons offline" is on.
bool isContentPath(String path) {
  final s = _segs(path);
  if (s.length < 3 || s[0] != 'system') return false;
  if (s[1] == 'lessons' || s[1] == 'questions') return true;
  if (s[1] == 'files' && s.length == 4 && s[3] == 'download') return true;
  // A node's files list (notes, papers).
  return s.length >= 4 && s[3] == 'files' && const {'curriculums', 'grades', 'subjects', 'topics'}.contains(s[1]);
}

const _never = {'holds', 'signals', 'sessions', 'contents', 'cv', 'export', 'download', 'versions', 'messages', 'feedback'};
const _kept = {
  'me', 'counts', 'catalogue', 'schools', 'users', 'staff', 'departments', 'roles', 'relations', 'countries', 'curriculums', 'grades', 'subjects',
  'topics', 'tickets', 'invoices', 'plans', 'subscriptions', 'reviews', 'jobs', 'testimonials', 'openings', 'applications', 'interviews', 'suspensions', 'tallies',
};

/// The default store: lists and records, never content or secrets.
bool keepPath(String path) {
  final s = _segs(path);
  if (s.isEmpty) return false;
  if (s[0] == 'public') return s.length == 2 && (s[1] == 'countries' || s[1] == 'curriculums');
  if (s[0] == 'account') return s.length == 1;
  if (s[0] != 'system' || s.length < 2) return false;
  if (s.skip(2).any(_never.contains)) return false;
  // An AI run's result is generated content: only the list is kept.
  if (s[1] == 'jobs' && s.length > 2) return false;
  // A ticket's own thread is private chat: the list is kept, and the thread loads when opened.
  return _kept.contains(s[1]);
}

/// The kind of signal that concerns an answer path, or null.
String? kindOfPath(String path) {
  final s = _segs(path);
  if (s.isEmpty) return null;
  if (s[0] == 'public' && s.length > 1) return s[1] == 'countries' ? 'countries' : 'curriculum';
  if (s[0] == 'account') return 'users';
  if (s[0] != 'system' || s.length < 2) return null;
  const map = {
    'schools': 'schools', 'users': 'users', 'suspensions': 'users', 'staff': 'staff', 'departments': 'departments', 'roles': 'roles', 'relations': 'roles',
    'permissions': 'roles', 'holds': 'roles', 'curriculums': 'curriculum', 'grades': 'curriculum', 'subjects': 'curriculum', 'topics': 'curriculum',
    'lessons': 'curriculum', 'questions': 'curriculum', 'formats': 'curriculum', 'bands': 'curriculum', 'files': 'curriculum', 'countries': 'countries',
    'tickets': 'tickets', 'invoices': 'billing', 'plans': 'billing', 'subscriptions': 'billing', 'payments': 'billing', 'reviews': 'reviews', 'jobs': 'jobs',
    'testimonials': 'testimonials', 'openings': 'hiring', 'applications': 'hiring', 'interviews': 'hiring', 'offers': 'hiring', 'trials': 'hiring',
  };
  return map[s[1]];
}

bool _hasId(String path) => _segs(path).any(_hex.hasMatch);

/// A change (kind, id) makes an answer stale when it is of that kind and is a list or total (no id in its
/// path) or names that id. Answers about other records of the kind stay fresh: they did not change.
bool touches(String kind, String id, String path) {
  if (path == '/system/counts') return true;
  if (kindOfPath(path) != kind) return false;
  if (id.isEmpty || !_hasId(path)) return true;
  return path.toLowerCase().contains(id.toLowerCase());
}

/// After this client's own write: everything of the same kind may have changed.
bool touchedByWrite(String writePath, String path) {
  if (path == '/system/counts') return true;
  final k = kindOfPath(writePath);
  return k != null && kindOfPath(path) == k;
}

void applyRules(ReadCache c) {
  c.shouldKeep = keepPath;
  c.isContent = isContentPath;
}
