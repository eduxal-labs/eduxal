// "Search or jump to" (Ctrl/Cmd+K): pages and actions the caller may use, plus live school and
// people search when they may search those.

import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:go_router/go_router.dart';

import 'api.dart';
import 'nav.dart';
import 'pages/account.dart';
import 'permissions.dart';
import 'session.dart';

class _Item {
  const _Item(this.group, this.label, this.icon, this.path, {this.meta});
  final String group;
  final String label;
  final IconData icon;
  final String path;
  final String? meta;
}

List<_Item> _actions() {
  bool c(String r, String a) => session.canAny(r, a);
  return [
    for (final s in visibleSections()) _Item('Pages', s.label, s.icon, s.path),
    if (c('schools', 'register')) const _Item('Actions', 'Register a school', Icons.add, '/schools?new=1'),
    if (c('employments', 'hire')) const _Item('Actions', 'Hire staff', Icons.person_add_alt, '/staff?new=1'),
    if (c('departments', 'create')) const _Item('Actions', 'Add a department', Icons.apartment_outlined, '/departments?new=1'),
    if (c('roles', 'create')) const _Item('Actions', 'New role', Icons.key_outlined, '/roles?new=1'),
    if (c('relations', 'assign role')) const _Item('Actions', 'Grant a role', Icons.shield_outlined, '/roles?grant=1'),
    if (c('curriculums', 'create')) const _Item('Actions', 'Add a curriculum', Icons.menu_book_outlined, '/curriculum?new=1'),
    if (c('countries', 'add')) const _Item('Actions', 'Add a country', Icons.public, '/countries?new=1'),
    if (c('tickets', 'list')) const _Item('Actions', 'My tickets', Icons.inbox_outlined, '/tickets?mine=1'),
    if (c('suspensions', 'list')) const _Item('Actions', 'Open suspensions', Icons.block, '/users?tab=suspensions'),
    if (c('reviews', 'approve')) const _Item('Actions', 'Review queue', Icons.rate_review_outlined, '/reviews'),
    if (c('reviews', 'view')) const _Item('Actions', 'My reviews', Icons.history, '/reviews?tab=mine'),
    if (c('tallies', 'view own curriculum leaderboard') || c('tallies', 'view all'))
      const _Item('Actions', 'Reviewer leaderboard', Icons.emoji_events_outlined, '/reviews?tab=board'),
    if (c('invoices', 'issue')) const _Item('Actions', 'Draft an invoice', Icons.receipt_long_outlined, '/billing/invoices?new=1'),
    if (c('invoices', 'view')) const _Item('Actions', 'Overdue invoices', Icons.account_balance_wallet_outlined, '/billing/invoices?status=3'),
    if (c('subscriptions', 'subscribe')) const _Item('Actions', 'Subscribe a school', Icons.school_outlined, '/billing/subscriptions?new=1'),
    if (c('plans', 'create')) const _Item('Actions', 'New plan', Icons.layers_outlined, '/billing/plans?new=1'),
    if (c('openings', 'create')) const _Item('Actions', 'New opening', Icons.person_search_outlined, '/hiring?new=1'),
    if (c('jobs', 'view')) const _Item('Actions', 'Failed AI runs', Icons.auto_awesome_outlined, '/ai?status=failed'),
    const _Item('Account', 'Profile', Icons.person_outline, '#profile'),
    const _Item('Account', 'My sessions', Icons.devices_outlined, '#sessions'),
    const _Item('Account', 'Permissions', Icons.verified_user_outlined, '#permissions'),
  ];
}

Future<void> openPalette(BuildContext context) {
  final wide = isWide(context);
  final body = _Palette(
    onGo: (p) {
      Navigator.of(context, rootNavigator: true).pop();
      // Account items open sheets, not pages.
      if (p == '#profile') {
        openProfile(context);
        return;
      }
      if (p == '#sessions') {
        openSessions(context);
        return;
      }
      if (p == '#permissions') {
        openPermissions(context);
        return;
      }
      GoRouter.of(context).go(p);
    },
  );
  if (wide) {
    return showDialog(
      context: context,
      barrierColor: Ex.ink.withValues(alpha: 0.18),
      builder: (_) => Align(
        alignment: const Alignment(0, -0.6),
        child: Material(
          color: Ex.white,
          borderRadius: BorderRadius.circular(18),
          elevation: 16,
          clipBehavior: Clip.antiAlias,
          child: SizedBox(width: 620, height: 480, child: body),
        ),
      ),
    );
  }
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => Scaffold(body: SafeArea(child: body)),
    ),
  );
}

class _Palette extends StatefulWidget {
  const _Palette({required this.onGo});
  final ValueChanged<String> onGo;
  @override
  State<_Palette> createState() => _PaletteState();
}

class _PaletteState extends State<_Palette> {
  final _q = TextEditingController();
  List<_Item> _remote = [];
  Timer? _debounce;
  int _active = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _q.dispose();
    super.dispose();
  }

  void _changed(String q) {
    setState(() => _active = 0);
    _debounce?.cancel();
    if (q.trim().length < 2) {
      setState(() => _remote = []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 250), () => _search(q.trim()));
  }

  Future<void> _search(String q) async {
    final out = <_Item>[];
    final jobs = <Future<void>>[];
    if (session.canAny('schools', 'list')) {
      jobs.add(
        api.schools(q: q, limit: 6).then((p) {
          for (final s in p.list('items')) {
            out.add(_Item('Schools', s.str('name'), Icons.school_outlined, '/schools/${s['id']}', meta: session.countryName(s.str('country'))));
          }
        }, onError: (_) {}),
      );
    }
    if (session.canAny('users', 'search')) {
      final phone = RegExp(r'^\+?\d{6,}$').hasMatch(q.replaceAll(' ', ''));
      jobs.add(
        api.users(q: phone ? null : q, phone: phone ? q.replaceAll(' ', '') : null, limit: 6).then((p) {
          for (final u in p.list('items')) {
            out.add(_Item('People', u.str('name'), Icons.person_outline, '/users/${u['id']}', meta: u.str('phone')));
          }
        }, onError: (_) {}),
      );
    }
    await Future.wait(jobs);
    if (mounted && _q.text.trim() == q) setState(() => _remote = out);
  }

  List<_Item> get _items {
    final q = _q.text.trim().toLowerCase();
    final local = _actions().where((i) => q.isEmpty || i.label.toLowerCase().contains(q)).toList();
    return [...local, ..._remote];
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    String? lastGroup;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Row(
            children: [
              if (!isWide(context)) IconButton(tooltip: 'Close', onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.arrow_back)),
              Expanded(
                child: TextField(
                  controller: _q,
                  autofocus: true,
                  onChanged: _changed,
                  onSubmitted: (_) {
                    if (items.isNotEmpty) widget.onGo(items[_active.clamp(0, items.length - 1)].path);
                  },
                  decoration: const InputDecoration(hintText: 'Search pages, actions, schools, people…', prefixIcon: Icon(Icons.search)),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const EmptyState(icon: Icons.search_off, title: 'Nothing matches', body: 'Try a school name, a person or a phone number.')
              : ListView.builder(
                  itemCount: items.length,
                  padding: const EdgeInsets.only(bottom: 12),
                  itemBuilder: (c, i) {
                    final it = items[i];
                    final head = it.group != lastGroup;
                    lastGroup = it.group;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (head)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                            child: Text(
                              it.group.toUpperCase(),
                              style: Ex.text(size: 11.5, weight: FontWeight.w700, color: Ex.muted),
                            ),
                          ),
                        ListTile(
                          dense: true,
                          selected: i == _active,
                          selectedTileColor: Ex.paper3,
                          leading: Icon(it.icon, size: 20),
                          title: Text(it.label),
                          subtitle: it.meta == null ? null : Text(it.meta!),
                          onTap: () => widget.onGo(it.path),
                        ),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }
}
