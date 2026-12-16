import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/theme.dart';
import '../../core/formatting.dart';
import '../../core/shimmer.dart';
import '../../core/widgets.dart';
import '../../shared/admin_repository.dart';
import '../../shared/models.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => QueryView(
    value: ref.watch(dashboardProvider),
    loading: 'Loading dashboard…',
    loadingBuilder: (_) => const DashboardShimmer(),
    errorTitle: 'Could Not Load Dashboard',
    retry: () => ref.invalidate(dashboardProvider),
    builder: (data) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ResponsiveGrid(
          minWidth: 185,
          children: [
            _Stat(
              'Total Registered Users',
              countFormat.format(data.users),
              'Mobile application accounts',
              LucideIcons.users,
            ),
            _Stat(
              'Total Households',
              countFormat.format(data.households),
              'Shared expense pools',
              LucideIcons.usersRound,
            ),
            _Stat(
              'Total Expenses',
              countFormat.format(data.expenses),
              'Audited transactions',
              LucideIcons.receipt,
            ),
            _Stat(
              'Recorded Volume',
              money(data.volume),
              data.latestSample
                  ? 'Up to 25 latest transactions'
                  : 'Sample of up to 50 transactions',
              LucideIcons.wallet,
            ),
          ],
        ),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, constraints) {
            final chart = _TrendChart(
              points: data.trend,
              latestSample: data.latestSample,
            );
            final users = _RecentUsers(users: data.recentUsers);
            if (constraints.maxWidth < 820) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [chart, const SizedBox(height: 20), users],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 2, child: chart),
                const SizedBox(width: 20),
                Expanded(child: users),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const SectionTitle(
              'Recently Created Households',
              subtitle: 'Shared group expense accounts',
            ),
            TextButton.icon(
              onPressed: () => context.go('/groups'),
              label: const Text('Manage Households'),
              icon: const Icon(LucideIcons.arrowRight, size: 14),
              iconAlignment: IconAlignment.end,
            ),
          ],
        ),
        const SizedBox(height: 10),
        PortalTable<Household>(
          rows: data.recentHouseholds,
          onOpen: (group) =>
              context.go('/groups/${Uri.encodeComponent(group.id)}'),
          emptyTitle: 'No households found',
          columns: [
            (title: 'Household Name', cell: (group) => Text(group.displayName)),
            (
              title: 'Category',
              cell: (group) =>
                  Text(titleCase(label(group.category, 'General'))),
            ),
            (
              title: 'Invite Code',
              cell: (group) =>
                  BadgeLabel(label(group.inviteCode), accent: false),
            ),
            (title: 'Members', cell: (group) => Text('${group.memberCount}')),
            (
              title: 'Created Date',
              cell: (group) => Text(dateLabel(group.createdAt, short: true)),
            ),
          ],
        ),
      ],
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat(this.title, this.value, this.subtitle, this.icon);
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  style: styles.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: .55,
                  ),
                ),
              ),
              const SizedBox(width: 7),
              IconTile(child: Icon(icon)),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: styles.headlineSmall),
          ),
          const SizedBox(height: 4),
          Text(subtitle, style: styles.bodySmall, maxLines: 2),
        ],
      ),
    );
  }
}

class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.points, required this.latestSample});
  final List<TrendPoint> points;
  final bool latestSample;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final style = theme.textTheme.bodySmall?.copyWith(fontSize: 10);
    final min = points.fold<double>(
      0,
      (min, point) => math.min(min, point.amount.toDouble()),
    );
    final max = points.fold<double>(
      0,
      (max, point) => math.max(max, point.amount.toDouble()),
    );
    final axisCurrency = NumberFormat.compactCurrency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 1,
    );
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              const SectionTitle(
                'Recent Expense Trends',
                subtitle: 'Timeline of recorded expenditures',
              ),
              BadgeLabel(
                latestSample ? 'Firestore Data' : 'Firestore Sample',
                icon: LucideIcons.trendingUp,
              ),
            ],
          ),
          const SizedBox(height: 19),
          SizedBox(
            height: 248,
            child: points.isEmpty
                ? const StatusMessage(
                    title: 'No expenses recorded',
                    icon: LucideIcons.chartNoAxesCombined,
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final maxLabels = math.max(
                        2,
                        (constraints.maxWidth - 48) ~/ 57,
                      );
                      final interval = math
                          .max(1, (points.length / maxLabels).ceil())
                          .toDouble();
                      return Semantics(
                        image: true,
                        label:
                            'Expense trends. ${points.map((point) => '${point.label}: ${money(point.amount)}').join(', ')}',
                        child: LineChart(
                          LineChartData(
                            minX: points.length == 1 ? -.5 : 0,
                            maxX: points.length == 1
                                ? .5
                                : (points.length - 1).toDouble(),
                            minY: min,
                            maxY: min == max
                                ? min + 1
                                : max + (max - min) * .15,
                            borderData: FlBorderData(show: false),
                            gridData: FlGridData(
                              drawVerticalLine: false,
                              getDrawingHorizontalLine: (_) => FlLine(
                                color: colors.outlineVariant,
                                strokeWidth: 1,
                                dashArray: [3, 3],
                              ),
                            ),
                            titlesData: FlTitlesData(
                              topTitles: const AxisTitles(),
                              rightTitles: const AxisTitles(),
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 51,
                                  maxIncluded: false,
                                  getTitlesWidget: (value, meta) =>
                                      SideTitleWidget(
                                        meta: meta,
                                        child: Text(
                                          axisCurrency.format(value),
                                          style: style,
                                        ),
                                      ),
                                ),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 25,
                                  minIncluded: false,
                                  maxIncluded: false,
                                  interval: interval,
                                  getTitlesWidget: (value, meta) {
                                    final i = value.round();
                                    if (i < 0 ||
                                        i >= points.length ||
                                        value != i) {
                                      return const SizedBox.shrink();
                                    }
                                    return SideTitleWidget(
                                      meta: meta,
                                      fitInside:
                                          SideTitleFitInsideData.fromTitleMeta(
                                            meta,
                                          ),
                                      child: Text(
                                        points[i].label,
                                        style: style,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            lineTouchData: LineTouchData(
                              touchTooltipData: LineTouchTooltipData(
                                fitInsideHorizontally: true,
                                fitInsideVertically: true,
                                getTooltipColor: (_) =>
                                    colors.surfaceContainerHigh,
                                getTooltipItems: (spots) => [
                                  for (final spot in spots)
                                    LineTooltipItem(
                                      '${points[spot.x.toInt()].label}\n${money(spot.y)}',
                                      TextStyle(
                                        color: colors.onSurface,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            lineBarsData: [
                              LineChartBarData(
                                spots: [
                                  for (final (index, point) in points.indexed)
                                    FlSpot(
                                      index.toDouble(),
                                      point.amount.toDouble(),
                                    ),
                                ],
                                isCurved: true,
                                preventCurveOverShooting: true,
                                color: chartGreen,
                                barWidth: 2.5,
                                dotData: FlDotData(show: points.length == 1),
                                belowBarData: BarAreaData(
                                  show: points.length > 1,
                                  gradient: const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0x5010b981),
                                      Color(0x0010b981),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          duration: Duration.zero,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _RecentUsers extends StatelessWidget {
  const _RecentUsers({required this.users});
  final List<UserRecord> users;

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            const SectionTitle('Recent Registrations'),
            TextButton.icon(
              onPressed: () => context.go('/users'),
              label: const Text('View All'),
              icon: const Icon(LucideIcons.arrowRight, size: 14),
              iconAlignment: IconAlignment.end,
            ),
          ],
        ),
        if (users.isEmpty)
          const StatusMessage(
            title: 'No user profiles found',
            icon: LucideIcons.users,
          )
        else
          for (final user in users)
            ListTile(
              contentPadding: EdgeInsets.zero,
              onTap: () => context.go('/users/${Uri.encodeComponent(user.id)}'),
              leading: IconTile(
                accent: false,
                round: true,
                child: Text(initial(user.name ?? '', 'U')),
              ),
              title: Text(
                user.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              subtitle: Text(
                label(user.email, 'No email attached'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              trailing: Text(
                dateLabel(user.createdAt, short: true),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
      ],
    ),
  );
}
