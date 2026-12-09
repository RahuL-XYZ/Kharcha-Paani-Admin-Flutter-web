import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/widgets.dart';
import '../features/auth/auth.dart';
import '../features/auth/auth_pages.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/expenses/expenses_pages.dart';
import '../features/groups/groups_pages.dart';
import '../features/settings/settings_page.dart';
import '../features/users/users_pages.dart';
import 'admin_shell.dart';

const _sections = {'dashboard', 'users', 'groups', 'expenses', 'settings'};
const _detailSections = {'users', 'groups', 'expenses'};

bool _validId(String id) =>
    id.isNotEmpty && id != '.' && id != '..' && !id.contains('/');

bool _adminPath(Uri uri) {
  if (uri.path == '/') return true;
  return switch (uri.pathSegments) {
    [final section] => _sections.contains(section),
    [final section, final id] =>
      _detailSections.contains(section) && _validId(id),
    _ => false,
  };
}

String _destination(String? value) {
  final uri = value == null ? null : Uri.tryParse(value);
  if (uri == null ||
      uri.hasScheme ||
      uri.hasAuthority ||
      !uri.path.startsWith('/') ||
      !_adminPath(uri)) {
    return '/dashboard';
  }
  return uri.path == '/' ? '/dashboard' : uri.toString();
}

String? sessionRedirect(Uri uri, AsyncValue<AdminSession?> session) {
  final path = uri.path;
  final waiting = path == '/session';
  final login = path == '/login';
  final unauthorized = path == '/unauthorized';
  final protected =
      path == '/' ||
      (uri.pathSegments.isNotEmpty &&
          _sections.contains(uri.pathSegments.first));
  if (!waiting && !login && !unauthorized && !protected) return null;

  final destination = protected
      ? _destination(uri.toString())
      : _destination(uri.queryParameters['next']);
  String withDestination(String route) =>
      Uri(path: route, queryParameters: {'next': destination}).toString();
  if (session.isLoading || session.hasError) {
    return waiting ? null : withDestination('/session');
  }

  final user = session.asData?.value;
  if (user == null) return login ? null : withDestination('/login');
  if (!user.isAdmin) {
    return unauthorized ? null : withDestination('/unauthorized');
  }
  if (waiting || login || unauthorized || path == '/') return destination;
  return null;
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  final router = GoRouter(
    refreshListenable: refresh,
    redirect: (_, state) =>
        sessionRedirect(state.uri, ref.read(sessionProvider)),
    errorBuilder: (_, _) => const _NotFoundPage(),
    routes: [
      GoRoute(path: '/', redirect: (_, _) => '/dashboard'),
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/session', builder: (_, _) => const SessionPage()),
      GoRoute(
        path: '/unauthorized',
        builder: (_, _) => const UnauthorizedPage(),
      ),
      ShellRoute(
        builder: (_, state, child) =>
            AdminShell(path: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/dashboard',
            builder: (_, _) => const AdminPage(child: DashboardPage()),
          ),
          GoRoute(
            path: '/users',
            builder: (_, _) => const AdminPage(child: UsersPage()),
          ),
          GoRoute(
            path: '/users/:id',
            builder: (_, state) {
              final id = state.pathParameters['id']!;
              return _validId(id)
                  ? AdminPage(child: UserDetailsPage(id: id))
                  : const _NotFoundPage();
            },
          ),
          GoRoute(
            path: '/groups',
            builder: (_, _) => const AdminPage(child: GroupsPage()),
          ),
          GoRoute(
            path: '/groups/:id',
            builder: (_, state) {
              final id = state.pathParameters['id']!;
              return _validId(id)
                  ? AdminPage(child: GroupDetailsPage(id: id))
                  : const _NotFoundPage();
            },
          ),
          GoRoute(
            path: '/expenses',
            builder: (_, _) => const AdminPage(child: ExpensesPage()),
          ),
          GoRoute(
            path: '/expenses/:id',
            builder: (_, state) {
              final id = state.pathParameters['id']!;
              return _validId(id)
                  ? AdminPage(
                      child: ExpenseDetailsPage(
                        id: id,
                        householdId: state.uri.queryParameters['householdId'],
                      ),
                    )
                  : const _NotFoundPage();
            },
          ),
          GoRoute(
            path: '/settings',
            builder: (_, _) => const AdminPage(child: SettingsPage()),
          ),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});

class _NotFoundPage extends StatelessWidget {
  const _NotFoundPage();

  @override
  Widget build(BuildContext context) => StandalonePanel(
    child: StatusMessage(
      title: 'Page Not Found',
      message: 'The requested admin page or resource does not exist.',
      icon: LucideIcons.circleAlert,
      action: FilledButton(
        onPressed: () => context.go('/dashboard'),
        child: const Text('Return to Dashboard'),
      ),
    ),
  );
}
