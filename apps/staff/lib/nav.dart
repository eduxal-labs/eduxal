// The sections of the app, grouped as in the sidebar, and who sees each one.
// A section the caller cannot use is hidden, not greyed.

import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_core/eduxal_core.dart';

import 'session.dart';

class Section {
  const Section(this.id, this.label, this.short, this.icon, this.path, this.group, this.visible);
  final String id;
  final String label;
  final String short;
  final IconData icon;
  final String path;
  final String group;
  final bool Function() visible;
}

bool Function() _any(List<(String, String)> pairs) =>
    () => pairs.any((p) => session.canAny(p.$1, p.$2));

final sections = <Section>[
  Section('home', 'Overview', 'Home', LucideIcons.house, '/', 'Overview', () => true),
  Section('schools', 'Schools', 'Schools', LucideIcons.graduationCap, '/schools', 'Operations', _any([('schools', 'list')])),
  Section('support', 'Users', 'Users', LucideIcons.users, '/users', 'Operations', _any([('users', 'search'), ('suspensions', 'list')])),
  Section('tickets', 'Tickets', 'Tickets', LucideIcons.appWindow, '/tickets', 'Operations', _any([('tickets', 'list')])),
  Section(
    'billing',
    'Billing',
    'Billing',
    LucideIcons.creditCard,
    '/billing',
    'Operations',
    _any([('invoices', 'view'), ('subscriptions', 'view'), ('plans', 'view')]),
  ),
  Section('curriculum', 'Curriculum', 'Content', LucideIcons.book, '/curriculum', 'Content', _any([('curriculums', 'view')])),
  Section('reviews', 'Reviews', 'Reviews', LucideIcons.squareCheckBig, '/reviews', 'Content', _any([('reviews', 'view')])),
  Section('jobs', 'AI runs', 'AI', LucideIcons.clipboardCheck, '/ai', 'Content', _any([('jobs', 'view')])),
  Section('testimonials', 'Testimonials', 'Voices', LucideIcons.quote, '/testimonials', 'Content', _any([('testimonials', 'view all')])),
  Section(
    'countries',
    'Countries',
    'Countries',
    LucideIcons.globe,
    '/countries',
    'Content',
    _any([('countries', 'view'), ('countries', 'add'), ('countries', 'edit')]),
  ),
  Section('staff', 'Staff', 'Staff', LucideIcons.user, '/staff', 'Company', _any([('staff', 'list')])),
  Section('departments', 'Departments', 'Teams', LucideIcons.building2, '/departments', 'Company', _any([('departments', 'view')])),
  Section('roles', 'Roles', 'Roles', LucideIcons.key, '/roles', 'Company', _any([('roles', 'list'), ('relations', 'list holders')])),
  Section('hiring', 'Hiring', 'Hiring', LucideIcons.userPlus, '/hiring', 'Company', _any([('openings', 'list'), ('applications', 'list')])),
];

const groups = ['Overview', 'Operations', 'Content', 'Company'];

List<Section> visibleSections() => sections.where((s) => s.visible()).toList();

/// The section a path belongs to.
Section? sectionOf(String path) {
  for (final s in sections) {
    if (s.path == '/' ? path == '/' : (path == s.path || path.startsWith('${s.path}/'))) return s;
  }
  return null;
}
