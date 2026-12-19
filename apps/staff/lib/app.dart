// Gates the app on the session (sign-in, not-staff and error screens), then the routed shell.
// Routes mirror the web dashboard's addresses, so a link copied from one works in the other.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:go_router/go_router.dart';

import 'pages/account.dart';
import 'pages/billing.dart';
import 'pages/countries.dart';
import 'pages/curriculum.dart';
import 'pages/departments.dart';
import 'pages/hiring.dart';
import 'pages/jobs.dart';
import 'pages/overview.dart';
import 'pages/reviews.dart';
import 'pages/roles.dart';
import 'pages/schools.dart';
import 'pages/staff.dart';
import 'pages/testimonials.dart';
import 'pages/tickets.dart';
import 'pages/users.dart';
import 'route_args.dart';
import 'session.dart';
import 'shell.dart';
import 'sign_in.dart';

typedef PageFor = Widget Function(RouteArgs args);

/// A path with optional trailing parameters: '/billing' + ['tab', 'id'] matches /billing, /billing/x, /billing/x/y.
List<GoRoute> _opt(String base, List<String> names, PageFor page) => [
  for (var k = 0; k <= names.length; k++)
    GoRoute(
      path: base + names.take(k).map((n) => '/:$n').join(),
      pageBuilder: (c, s) => NoTransitionPage(
        key: ValueKey(base),
        child: page(RouteArgs(params: s.pathParameters, query: s.uri.queryParameters)),
      ),
    ),
];

final router = GoRouter(
  initialLocation: '/',
  routes: [
    ShellRoute(
      builder: (c, s, child) => Shell(location: s.uri.path, child: child),
      routes: [
        ..._opt('/', [], (a) => OverviewPage(args: a)),
        ..._opt('/schools', ['id'], (a) => SchoolsPage(args: a)),
        ..._opt('/users', ['id'], (a) => UsersPage(args: a)),
        ..._opt('/staff', ['id'], (a) => StaffPage(args: a)),
        ..._opt('/departments', ['id'], (a) => DepartmentsPage(args: a)),
        ..._opt('/roles', ['id'], (a) => RolesPage(args: a)),
        // curriculum/<curriculum>/<grade>/<subject>/<topic>/<lesson>: params p1..p5
        ..._opt('/curriculum', ['p1', 'p2', 'p3', 'p4', 'p5'], (a) => CurriculumPage(args: a)),
        ..._opt('/countries', [], (a) => CountriesPage(args: a)),
        ..._opt('/testimonials', [], (a) => TestimonialsPage(args: a)),
        ..._opt('/tickets', ['id'], (a) => TicketsPage(args: a)),
        ..._opt('/billing', ['tab', 'id'], (a) => BillingPage(args: a)),
        ..._opt('/reviews', ['kind', 'id'], (a) => ReviewsPage(args: a)),
        ..._opt('/hiring', ['opening', 'app'], (a) => HiringPage(args: a)),
        ..._opt('/ai', ['id'], (a) => JobsPage(args: a)),
        ..._opt('/profile', [], (a) => const ProfilePage()),
        ..._opt('/more', [], (a) => const MorePage()),
      ],
    ),
  ],
  errorBuilder: (c, s) => Scaffold(
    body: EmptyState(
      icon: Icons.info_outline,
      title: 'Nothing here',
      action: OutlinedButton(onPressed: () => c.go('/'), child: const Text('Go to overview')),
    ),
  ),
);

class StaffApp extends StatelessWidget {
  const StaffApp({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final theme = eduxalTheme();
        if (session.status == Status.ready) {
          return MaterialApp.router(
            title: 'Console',
            debugShowCheckedModeBanner: false,
            theme: theme,
            scaffoldMessengerKey: messengerKey,
            routerConfig: router,
          );
        }
        return MaterialApp(
          title: 'Console',
          debugShowCheckedModeBanner: false,
          theme: theme,
          scaffoldMessengerKey: messengerKey,
          home: switch (session.status) {
            Status.signedOut => const SignInPage(),
            Status.notStaff => _Notice(
              icon: Icons.shield_outlined,
              title: 'This app is for Eduxal staff',
              body:
                  '${session.account == null ? '' : 'You are signed in as ${session.account!.str('name')} (${session.account!.str('phone')}). '}'
                  'Schools, teachers and families use the Eduxal app. If you work at Eduxal, ask an Admin to add you as staff, then sign in again.',
            ),
            Status.suspended => const _Notice(
              icon: Icons.block,
              title: 'This account is suspended',
              body: 'Contact Eduxal support if you think this is a mistake.',
            ),
            Status.error => _Notice(icon: Icons.error_outline, title: 'Could not load your access', body: errorText(session.loadError), retry: true),
            _ => const _Splash(),
          },
        );
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Semantics(
        label: 'Loading',
        child: Image(image: Ex.logo, width: 56, height: 56),
      ),
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.title, required this.body, this.retry = false});
  final IconData icon;
  final String title;
  final String body;
  final bool retry;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(color: Ex.paper3, shape: BoxShape.circle),
                  child: Icon(icon, color: Ex.muted),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: Ex.heading(size: 24, weight: FontWeight.w800),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  body,
                  style: Ex.text(size: 15, color: Ex.muted, height: 1.5),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 10,
                  children: [
                    if (retry) FilledButton(onPressed: session.load, child: const Text('Try again')),
                    if (retry)
                      OutlinedButton(onPressed: session.signOut, child: const Text('Sign out'))
                    else
                      FilledButton(onPressed: session.signOut, child: const Text('Sign out')),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
