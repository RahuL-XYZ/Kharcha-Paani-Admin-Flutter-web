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

class GroupsPage extends StatelessWidget {
  const GroupsPage({super.key});

  @override
  Widget build(BuildContext context) => AuditList<Household>(
    source: householdsProvider.call,
    searchHint: 'Search by name, invite code or category…',
    matches: (group, search) => matchesSearch(search, [
      group.name,
      group.inviteCode,
      group.category,
      group.id,
    ]),
    onOpen: (group) => context.go('/groups/${Uri.encodeComponent(group.id)}'),
    errorTitle: 'Failed to Load Households',
    emptyTitle: 'No households found',
    emptyMessage: 'No household groups matched your search.',
    columns: [
      (
        title: 'Household / Group',
        cell: (group) => SizedBox(
          width: 252,
          child: RecordIdentity(
            leading: IconTile(child: Text(initial(group.name ?? '', 'H'))),
            title: group.displayName,
            subtitle: titleCase(label(group.category, 'General')),
          ),
        ),
      ),
      (
        title: 'Invite Code',
        cell: (group) => BadgeLabel(label(group.inviteCode)),
      ),
      (
        title: 'Total Members',
        cell: (group) =>
            BadgeLabel('${group.memberCount} members', accent: false),
      ),
      (
        title: 'Created Date',
        cell: (group) => Text(dateLabel(group.createdAt)),
      ),
    ],
  );
}

class GroupDetailsPage extends ConsumerWidget {
  const GroupDetailsPage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = householdDetailsProvider(id);
    return QueryView(
      value: ref.watch(provider),
      loading: 'Loading household details…',
      loadingBuilder: (_) =>
          const DetailShimmer(label: 'Loading household details…'),
      errorTitle: 'Failed to Load Household',
      retry: () => ref.invalidate(provider),
      builder: (details) => details == null
          ? const Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DetailHeading(
                  title: 'Household Not Found',
                  backTo: '/groups',
                  backLabel: 'Back to Groups',
                ),
                SizedBox(height: 16),
                Panel(
                  child: StatusMessage(title: 'Household document not found'),
                ),
              ],
            )
          : _GroupDetails(details: details),
    );
  }
}

class _GroupDetails extends StatefulWidget {
  const _GroupDetails({required this.details});
  final HouseholdDetails details;

  @override
  State<_GroupDetails> createState() => _GroupDetailsState();
}

class _GroupDetailsState extends State<_GroupDetails>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 3, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (household: group, :members, :expenses, :settlements) =
        widget.details;
    final volume = expenses.fold<num>(
      0,
      (total, expense) => total + expense.amount,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DetailHeading(
          title: group.displayName,
          subtitle: 'Invite Code: ${label(group.inviteCode)}',
          backTo: '/groups',
          backLabel: 'Back to Groups',
        ),
        const SizedBox(height: 20),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ResponsiveGrid(
                minWidth: 225,
                maxColumns: 2,
                children: [
                  RecordIdentity(
                    leading: const IconTile(
                      size: 52,
                      child: Icon(LucideIcons.usersRound),
                    ),
                    title: group.displayName,
                    subtitle:
                        '${titleCase(label(group.category, 'General'))} · Created ${dateLabel(group.createdAt)}',
                  ),
                  DetailField('Total Volume · fetched expenses', money(volume)),
                ],
              ),
              const SizedBox(height: 12),
              TabBar(
                controller: _tabs,
                tabAlignment: TabAlignment.start,
                isScrollable: true,
                tabs: [
                  Tab(text: 'Expenses (${expenses.length})'),
                  Tab(text: 'Members (${members.length})'),
                  Tab(text: 'Settlements (${settlements.length})'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        AnimatedBuilder(
          animation: _tabs,
          builder: (context, _) => switch (_tabs.index) {
            0 => _Ledger(expenses: expenses),
            1 => _Members(members: members),
            _ => _Settlements(settlements: settlements),
          },
        ),
      ],
    );
  }
}

class _Ledger extends StatelessWidget {
  const _Ledger({required this.expenses});
  final List<Expense> expenses;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionTitle(
        'Household Expense Ledger',
        subtitle: '${expenses.length} records',
      ),
      const SizedBox(height: 10),
      PortalTable<Expense>(
        rows: expenses,
        emptyTitle: 'No expenses recorded in this household yet.',
        columns: [
          (title: 'Expense Title', cell: (row) => Text(row.displayTitle)),
          (
            title: 'Amount',
            cell: (row) => Text(
              money(row.amount),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          (
            title: 'Category',
            cell: (row) => Text(titleCase(label(row.category, 'General'))),
          ),
          (
            title: 'Payer UID',
            cell: (row) => SelectableText(
              label(row.paidBy),
              style: const TextStyle(fontSize: 11),
            ),
          ),
          (
            title: 'Participants',
            cell: (row) => Text(
              '${row.participants.isEmpty ? 1 : row.participants.length} split',
            ),
          ),
          (title: 'Date', cell: (row) => Text(dateLabel(row.transactionDate))),
        ],
      ),
    ],
  );
}

class _Members extends StatelessWidget {
  const _Members({required this.members});
  final List<HouseholdMember> members;

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Household Member Directory'),
        const SizedBox(height: 14),
        if (members.isEmpty)
          const StatusMessage(title: 'No household members found')
        else
          ResponsiveGrid(
            minWidth: 235,
            maxColumns: 3,
            children: [
              for (final member in members)
                OutlinedButton(
                  onPressed: () =>
                      context.go('/users/${Uri.encodeComponent(member.id)}'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: RecordIdentity(
                      leading: IconTile(
                        accent: false,
                        round: true,
                        child: Text(initial(member.name ?? '', 'M')),
                      ),
                      title: label(member.name, 'Member'),
                      subtitle: member.email ?? member.id,
                      trailing: member.role == 'owner'
                          ? const BadgeLabel('Owner', accent: false)
                          : null,
                    ),
                  ),
                ),
            ],
          ),
      ],
    ),
  );
}

class _Settlements extends StatelessWidget {
  const _Settlements({required this.settlements});
  final List<Settlement> settlements;

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Settlement History'),
        const SizedBox(height: 14),
        if (settlements.isEmpty)
          const StatusMessage(title: 'No settlement records found.')
        else
          for (final settlement in settlements)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const IconTile(child: Icon(LucideIcons.circleCheck)),
              title: Text('Payment of ${money(settlement.amount)}'),
              subtitle: SelectableText(
                'From: ${label(settlement.fromUser)} → To: ${label(settlement.toUser)}\n${dateLabel(settlement.createdAt)}',
              ),
            ),
      ],
    ),
  );
}
