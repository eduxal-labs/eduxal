// The sections of the app, grouped as in the sidebar, and who sees each one.
// A section the caller cannot use is hidden, not greyed.

import 'package:material_ui/material_ui.dart';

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
  Section('home', 'Overview', 'Home', Icons.home_outlined, '/', 'Overview', () => true),
  Section('schools', 'Schools', 'Schools', Icons.school_outlined, '/schools', 'Operations', _any([('schools', 'list')])),
  Section(
    'support',
    'Users and support',
    'Support',
    Icons.support_agent_outlined,
    '/users',
    'Operations',
    _any([('users', 'search'), ('suspensions', 'list')]),
  ),
  Section('tickets', 'Tickets', 'Tickets', Icons.confirmation_number_outlined, '/tickets', 'Operations', _any([('tickets', 'list')])),
  Section(
    'billing',
    'Billing',
    'Billing',
    Icons.account_balance_wallet_outlined,
    '/billing',
    'Operations',
    _any([('invoices', 'view'), ('subscriptions', 'view'), ('plans', 'view')]),
  ),
  Section('curriculum', 'Curriculum', 'Content', Icons.menu_book_outlined, '/curriculum', 'Content', _any([('curriculums', 'view')])),
  Section('reviews', 'Reviews', 'Reviews', Icons.rate_review_outlined, '/reviews', 'Content', _any([('reviews', 'view')])),
  Section('jobs', 'AI runs', 'AI', Icons.auto_awesome_outlined, '/ai', 'Content', _any([('jobs', 'view')])),
  Section('testimonials', 'Testimonials', 'Voices', Icons.format_quote_outlined, '/testimonials', 'Content', _any([('testimonials', 'view all')])),
  Section(
    'countries',
    'Countries',
    'Countries',
    Icons.public,
    '/countries',
    'Content',
    _any([('countries', 'view'), ('countries', 'add'), ('countries', 'edit')]),
  ),
  Section('staff', 'Staff', 'Staff', Icons.badge_outlined, '/staff', 'Company', _any([('staff', 'list')])),
  Section('departments', 'Departments', 'Teams', Icons.apartment_outlined, '/departments', 'Company', _any([('departments', 'view')])),
  Section('roles', 'Roles and access', 'Access', Icons.key_outlined, '/roles', 'Company', _any([('roles', 'list'), ('relations', 'list holders')])),
  Section('hiring', 'Hiring', 'Hiring', Icons.person_search_outlined, '/hiring', 'Company', _any([('openings', 'list'), ('applications', 'list')])),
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
