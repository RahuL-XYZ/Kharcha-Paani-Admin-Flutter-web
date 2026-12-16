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

String expenseLocation(Expense expense) => Uri(
  pathSegments: ['', 'expenses', expense.id],
  queryParameters: {'householdId': expense.householdId ?? ''},
).toString();

class ExpensesPage extends ConsumerWidget {
  const ExpensesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AuditList<AuditExpense>(
    source: expensesProvider.call,
    searchHint: 'Search by title, group or category…',
    matches: (row, search) => matchesSearch(search, [
      row.expense.title,
      row.householdName,
      row.expense.category,
      row.expense.id,
    ]),
    onOpen: (row) => context.go(expenseLocation(row.expense)),
    onRefresh: () => ref.read(repositoryProvider).clearHouseholdNames(),
    categoryOf: (row) => row.expense.filterCategory,
    errorTitle: 'Failed to Load Expenses',
    emptyTitle: 'No expenses found',
    emptyMessage: 'No recorded transactions matched your search filters.',
    columns: [
      (title: 'Expense Item', cell: (row) => ExpenseIdentity(row.expense)),
      (
        title: 'Amount',
        cell: (row) => Text(
          money(row.expense.amount),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      (
        title: 'Household Group',
        cell: (row) => SizedBox(
          width: 150,
          child: BadgeLabel(row.householdName, accent: false),
        ),
      ),
      (
        title: 'Split & Participants',
        cell: (row) => Text(splitDescription(row.expense)),
      ),
      (
        title: 'Transaction Date',
        cell: (row) => Text(dateLabel(row.expense.transactionDate)),
      ),
    ],
  );
}

String splitDescription(Expense expense) {
  final count = expense.participants.isEmpty ? 1 : expense.participants.length;
  return '${expense.splitLabel} ($count ${count == 1 ? 'person' : 'people'})';
}

class ExpenseIdentity extends StatelessWidget {
  const ExpenseIdentity(this.expense, {super.key});
  final Expense expense;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 205,
    child: RecordIdentity(
      leading: const IconTile(child: Icon(LucideIcons.receipt)),
      title: expense.displayTitle,
      subtitle: titleCase(label(expense.category, 'General')),
    ),
  );
}

class ExpenseDetailsPage extends ConsumerWidget {
  const ExpenseDetailsPage({
    super.key,
    required this.id,
    required this.householdId,
  });

  final String id;
  final String? householdId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final household = householdId;
    if (household == null || household.isEmpty || household.contains('/')) {
      return const _MissingExpense(
        'Missing or invalid household context for this expense.',
      );
    }
    final provider = expenseDetailsProvider((
      householdId: household,
      expenseId: id,
    ));
    return QueryView(
      value: ref.watch(provider),
      loading: 'Loading expense details…',
      loadingBuilder: (_) => const DetailShimmer(
        label: 'Loading expense details…',
        fields: 8,
        showSecondaryPanel: false,
      ),
      errorTitle: 'Failed to Load Expense',
      retry: () => ref.invalidate(provider),
      builder: (expense) {
        if (expense == null) {
          return const _MissingExpense(
            'Expense record not found in Firestore.',
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DetailHeading(
              title: expense.displayTitle,
              subtitle: expense.id,
              backTo: '/expenses',
              backLabel: 'Back to Expenses',
            ),
            const SizedBox(height: 20),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    runSpacing: 12,
                    children: [
                      ExpenseIdentity(expense),
                      Text(
                        money(expense.amount),
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 12),
                  ResponsiveGrid(
                    minWidth: 200,
                    children: [
                      DetailField(
                        'Paid By (UID)',
                        label(expense.paidBy),
                        monospace: true,
                      ),
                      DetailField('Split Type', expense.splitLabel),
                      DetailField(
                        'Transaction Date',
                        dateLabel(expense.transactionDate),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Household Group',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          TextButton(
                            onPressed: () => context.go(
                              '/groups/${Uri.encodeComponent(household)}',
                            ),
                            child: Text(household),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  DetailField(
                    'Notes',
                    label(expense.notes, 'No notes recorded'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionTitle('Split Participants'),
                  const SizedBox(height: 12),
                  if (expense.participants.isEmpty)
                    const Text('No participant IDs recorded.')
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final id in expense.participants)
                          SelectableText(
                            id,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 12,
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

class _MissingExpense extends StatelessWidget {
  const _MissingExpense(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const DetailHeading(
        title: 'Expense Not Found',
        backTo: '/expenses',
        backLabel: 'Back to Expenses',
      ),
      const SizedBox(height: 16),
      Panel(
        child: StatusMessage(
          title: 'Expense Not Found',
          message: message,
          icon: LucideIcons.receipt,
        ),
      ),
    ],
  );
}
