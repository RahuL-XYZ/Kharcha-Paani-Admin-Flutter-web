import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/formatting.dart';
import '../core/widgets.dart';
import '../features/auth/auth.dart';
import '../features/auth/auth_pages.dart';
import 'theme.dart';

const _items = [
  (
    path: '/dashboard',
    label: 'Dashboard',
    title: 'Dashboard Overview',
    subtitle: 'Metrics and system pulse',
    icon: LucideIcons.layoutDashboard,
  ),
  (
    path: '/users',
    label: 'Users',
    title: 'User Management',
    subtitle: 'Inspect registered user accounts',
    icon: LucideIcons.users,
  ),
  (
    path: '/groups',
    label: 'Groups',
    title: 'Group Management',
    subtitle: 'Inspect shared expense groups',
    icon: LucideIcons.usersRound,
  ),
  (
    path: '/expenses',
    label: 'Expenses',
    title: 'Expense Records',
    subtitle: 'Audit recorded expense transactions',
    icon: LucideIcons.receipt,
  ),
  (
    path: '/settings',
    label: 'Settings',
    title: 'Admin Settings',
    subtitle: 'Admin configuration and system info',
    icon: LucideIcons.settings,
  ),
];

bool _inSection(String current, String section) =>
    current == section || current.startsWith('$section/');

class AdminShell extends ConsumerWidget {
  const AdminShell({super.key, required this.path, required this.child});
  final String path;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider).asData?.value;
    final item = _items.firstWhere(
      (item) => _inSection(path, item.path),
      orElse: () => _items.first,
    );
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= 768;
    return Scaffold(
      drawer: desktop
          ? null
          : Drawer(
              width: 256,
              shape: const RoundedRectangleBorder(),
              child: SafeArea(child: _Sidebar(path: path, inDrawer: true)),
            ),
      body: SafeArea(
        child: Row(
          children: [
            if (desktop) SizedBox(width: 256, child: _Sidebar(path: path)),
            Expanded(
              child: Column(
                children: [
                  _Header(
                    title: item.title,
                    subtitle: item.subtitle,
                    desktop: desktop,
                    user: user,
                  ),
                  Expanded(child: child),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AdminPage extends StatelessWidget {
  const AdminPage({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.all(MediaQuery.sizeOf(context).width >= 768 ? 32 : 16),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1216),
        child: SizedBox(width: double.infinity, child: child),
      ),
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.subtitle,
    required this.desktop,
    required this.user,
  });

  final String title;
  final String subtitle;
  final bool desktop;
  final AdminSession? user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    return Container(
      height: 64,
      padding: EdgeInsets.symmetric(horizontal: desktop ? 32 : 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(bottom: BorderSide(color: theme.dividerColor)),
      ),
      child: Row(
        children: [
          if (!desktop)
            IconButton(
              tooltip: 'Open navigation menu',
              onPressed: () => Scaffold.of(context).openDrawer(),
              icon: const Icon(LucideIcons.menu, size: 20),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge?.copyWith(fontSize: 18),
                ),
                if (width >= 560)
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const ThemeButton(),
          if (width >= 640) ...[
            const SizedBox(width: 10),
            const BadgeLabel('Administrator', icon: LucideIcons.shieldCheck),
          ],
          const SizedBox(width: 10),
          CircleAvatar(
            radius: 16,
            backgroundColor: emerald,
            foregroundColor: Colors.white,
            child: Text(
              initial(user?.email ?? '', 'A'),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          if (width >= 1024) ...[
            const SizedBox(width: 9),
            SizedBox(
              width: 140,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user?.name ?? user?.email ?? 'Admin User',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    user?.email ?? 'Authenticated',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Sidebar extends ConsumerWidget {
  const _Sidebar({required this.path, this.inDrawer = false});
  final String path;
  final bool inDrawer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const muted = Color(0xffa5b4c8);
    const accent = Color(0xff6ee7b7);
    const border = Color(0xff1e293b);
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: dark ? sidebarDark : sidebarLight,
      child: Column(
        children: [
          Container(
            height: 64,
            padding: EdgeInsets.symmetric(horizontal: inDrawer ? 14 : 22),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: border)),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xff123533),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    LucideIcons.wallet,
                    color: accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 11),
                const Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kharcha Paani',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'ADMIN PANEL',
                        style: TextStyle(
                          color: accent,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: .7,
                        ),
                      ),
                    ],
                  ),
                ),
                if (inDrawer)
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Close navigation menu',
                    color: muted,
                    icon: const Icon(LucideIcons.x, size: 17),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 24, 12, 12),
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: Text(
                    'NAVIGATION',
                    style: TextStyle(
                      color: muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: .7,
                    ),
                  ),
                ),
                for (final item in _items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: _NavItem(
                      label: item.label,
                      icon: item.icon,
                      selected: _inSection(path, item.path),
                      action: () {
                        if (inDrawer) Navigator.of(context).pop();
                        context.go(item.path);
                      },
                    ),
                  ),
              ],
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: border)),
            ),
            padding: const EdgeInsets.all(13),
            child: _NavItem(
              label: 'Sign Out',
              icon: LucideIcons.logOut,
              action: () => signOut(context, ref),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.action,
    this.selected = false,
  });
  final String label;
  final IconData icon;
  final VoidCallback action;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final color = selected ? const Color(0xff6ee7b7) : const Color(0xffa5b4c8);
    final radius = BorderRadius.circular(12);
    return Semantics(
      selected: selected,
      child: Material(
        color: selected ? const Color(0xff133433) : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          focusColor: const Color(0xff31465d),
          hoverColor: const Color(0xff233247),
          mouseCursor: SystemMouseCursors.click,
          onTap: action,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border(
                left: BorderSide(
                  color: selected ? color : Colors.transparent,
                  width: 2,
                ),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
            child: Row(
              children: [
                Icon(icon, size: 17, color: color),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
