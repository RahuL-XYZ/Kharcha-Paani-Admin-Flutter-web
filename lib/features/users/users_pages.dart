import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/formatting.dart';
import '../../core/shimmer.dart';
import '../../core/widgets.dart';
import '../../shared/admin_repository.dart';
import '../../shared/audit_list.dart';
import '../../shared/models.dart';

class UsersPage extends StatelessWidget {
  const UsersPage({super.key});

  @override
  Widget build(BuildContext context) => AuditList<UserRecord>(
    source: usersProvider.call,
    searchHint: 'Search by name, email or UID…',
    matches: (user, search) =>
        matchesSearch(search, [user.name, user.email, user.id]),
    onOpen: (user) => context.go('/users/${Uri.encodeComponent(user.id)}'),
    errorTitle: 'Failed to Load Users',
    emptyTitle: 'No users found',
    emptyMessage: 'No registered user profiles matched your search.',
    columns: [
      (
        title: 'User Profile',
        cell: (user) => SizedBox(
          width: 260,
          child: RecordIdentity(
            leading: IconTile(
              accent: false,
              round: true,
              child: Text(initial(user.name ?? '', 'U')),
            ),
            title: user.displayName,
            subtitle: label(user.email, 'No email attached'),
            trailing: user.isAdmin
                ? const BadgeLabel('Admin', icon: LucideIcons.shield)
                : null,
          ),
        ),
      ),
      (
        title: 'User ID (UID)',
        cell: (user) => Text(
          user.id,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
        ),
      ),
      (title: 'Joined Date', cell: (user) => Text(dateLabel(user.createdAt))),
      (
        title: 'Account Status',
        cell: (_) => const BadgeLabel('Active', icon: LucideIcons.userCheck),
      ),
    ],
  );
}

class UserDetailsPage extends ConsumerWidget {
  const UserDetailsPage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = userDetailsProvider(id);
    return QueryView(
      value: ref.watch(provider),
      loading: 'Loading user profile…',
      loadingBuilder: (_) =>
          const DetailShimmer(label: 'Loading user profile…'),
      errorTitle: 'Failed to Load User',
      retry: () => ref.invalidate(provider),
      builder: (details) {
        if (details == null) {
          return const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DetailHeading(
                title: 'User Not Found',
                backTo: '/users',
                backLabel: 'Back to Users',
              ),
              SizedBox(height: 16),
              Panel(child: StatusMessage(title: 'User document not found')),
            ],
          );
        }
        final user = details.user;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DetailHeading(
              title: user.displayName,
              subtitle: user.id,
              backTo: '/users',
              backLabel: 'Back to Users',
            ),
            const SizedBox(height: 20),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RecordIdentity(
                    leading: IconTile(
                      size: 54,
                      round: true,
                      child: Text(initial(user.name ?? '', 'U')),
                    ),
                    title: user.displayName,
                    subtitle: label(user.email, 'No email attached'),
                    trailing: user.isAdmin
                        ? const BadgeLabel(
                            'Administrator',
                            icon: LucideIcons.shieldCheck,
                          )
                        : null,
                  ),
                  const SizedBox(height: 18),
                  const Divider(),
                  const SizedBox(height: 12),
                  ResponsiveGrid(
                    minWidth: 240,
                    maxColumns: 3,
                    children: [
                      DetailField('User ID (UID)', user.id, monospace: true),
                      DetailField('Email Address', label(user.email)),
                      DetailField('Joined Date', dateLabel(user.createdAt)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionTitle(
                    'Associated Households',
                    subtitle: '${details.households.length} linked groups',
                  ),
                  const SizedBox(height: 12),
                  if (details.households.isEmpty)
                    const StatusMessage(
                      title: 'No associated households',
                      icon: LucideIcons.usersRound,
                    )
                  else
                    ResponsiveGrid(
                      minWidth: 245,
                      maxColumns: 3,
                      children: [
                        for (final household in details.households)
                          OutlinedButton(
                            onPressed: () => context.go(
                              '/groups/${Uri.encodeComponent(household.id)}',
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: RecordIdentity(
                                leading: const IconTile(
                                  child: Icon(LucideIcons.usersRound),
                                ),
                                title: household.displayName,
                                subtitle:
                                    'Invite Code: ${label(household.inviteCode)}',
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
