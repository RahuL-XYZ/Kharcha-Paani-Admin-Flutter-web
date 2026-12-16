import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'portal_errors.dart';
import 'shimmer.dart';

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      elevation: 1,
      shadowColor: const Color(0x170f172a),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.child,
    this.size = 38,
    this.round = false,
    this.accent = true,
  });
  final Widget child;
  final double size;
  final bool round;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: accent ? colors.primaryContainer : colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(round ? size / 2 : 12),
        border: Border.all(color: colors.outlineVariant),
      ),
      alignment: Alignment.center,
      child: IconTheme.merge(
        data: IconThemeData(
          size: size * .48,
          color: accent ? colors.primary : colors.onSurfaceVariant,
        ),
        child: DefaultTextStyle.merge(
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: accent ? colors.primary : colors.onSurfaceVariant,
          ),
          child: child,
        ),
      ),
    );
  }
}

class BadgeLabel extends StatelessWidget {
  const BadgeLabel(this.label, {super.key, this.icon, this.accent = true});
  final String label;
  final IconData? icon;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final color = accent ? colors.onPrimaryContainer : colors.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: accent ? colors.primaryContainer : colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class StatusMessage extends StatelessWidget {
  const StatusMessage({
    super.key,
    required this.title,
    this.message,
    this.action,
    this.icon = LucideIcons.inbox,
    this.loading = false,
  });

  final String title;
  final String? message;
  final Widget? action;
  final IconData icon;
  final bool loading;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      child: Semantics(
        liveRegion: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (loading)
              const Shimmer(child: ShimmerBox(width: 38, height: 38, radius: 12))
            else
              IconTile(child: Icon(icon)),
            const SizedBox(height: 12),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              const SizedBox(height: 5),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (action != null) ...[const SizedBox(height: 14), action!],
          ],
        ),
      ),
    ),
  );
}

class QueryView<T> extends StatelessWidget {
  const QueryView({
    super.key,
    required this.value,
    required this.loading,
    required this.errorTitle,
    required this.retry,
    required this.builder,
    this.loadingBuilder,
  });

  final AsyncValue<T> value;
  final String loading;
  final String errorTitle;
  final VoidCallback retry;
  final Widget Function(T data) builder;
  final WidgetBuilder? loadingBuilder;

  @override
  Widget build(BuildContext context) => value.when(
    skipLoadingOnRefresh: false,
    data: builder,
    loading: () =>
        loadingBuilder?.call(context) ??
        Panel(child: StatusShimmer(title: loading)),
    error: (error, _) => Panel(
      child: StatusMessage(
        title: errorTitle,
        message: portalError(error),
        icon: LucideIcons.circleAlert,
        action: OutlinedButton.icon(
          onPressed: retry,
          icon: const Icon(LucideIcons.refreshCw, size: 16),
          label: const Text('Try Again'),
        ),
      ),
    ),
  );
}

class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    super.key,
    required this.children,
    required this.minWidth,
    this.maxColumns = 4,
    this.gap = 16,
  });

  final List<Widget> children;
  final double minWidth;
  final int maxColumns;
  final double gap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = ((constraints.maxWidth + gap) / (minWidth + gap))
          .floor()
          .clamp(1, maxColumns);
      final width = (constraints.maxWidth - (columns - 1) * gap) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}

class DetailField extends StatelessWidget {
  const DetailField(
    this.label,
    this.value, {
    super.key,
    this.monospace = false,
  });

  final String label;
  final String value;
  final bool monospace;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.bodySmall),
        const SizedBox(height: 4),
        SelectableText(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            fontFamily: monospace ? 'monospace' : null,
          ),
        ),
      ],
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.subtitle});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleMedium),
      if (subtitle != null)
        Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

class DetailHeading extends StatelessWidget {
  const DetailHeading({
    super.key,
    required this.title,
    required this.backTo,
    required this.backLabel,
    this.subtitle,
  });

  final String title;
  final String backTo;
  final String backLabel;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TextButton.icon(
        onPressed: () => context.go(backTo),
        icon: const Icon(LucideIcons.arrowLeft, size: 16),
        label: Text(backLabel),
      ),
      const SizedBox(height: 7),
      Text(title, style: Theme.of(context).textTheme.titleLarge),
      if (subtitle != null)
        SelectableText(subtitle!, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

typedef TableCellBuilder<T> = Widget Function(T row);
typedef PortalColumn<T> = ({String title, TableCellBuilder<T> cell});

class PortalTable<T> extends StatefulWidget {
  const PortalTable({
    super.key,
    required this.columns,
    required this.rows,
    this.emptyTitle = 'No records found',
    this.emptyMessage,
    this.onOpen,
    this.footer,
  });

  final List<PortalColumn<T>> columns;
  final List<T> rows;
  final String emptyTitle;
  final String? emptyMessage;
  final ValueChanged<T>? onOpen;
  final Widget? footer;

  @override
  State<PortalTable<T>> createState() => _PortalTableState<T>();
}

class _PortalTableState<T> extends State<PortalTable<T>> {
  final _horizontal = ScrollController();

  @override
  void dispose() {
    _horizontal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Panel(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.rows.isEmpty)
            StatusMessage(
              title: widget.emptyTitle,
              message: widget.emptyMessage,
            )
          else
            LayoutBuilder(
              builder: (context, constraints) => Scrollbar(
                controller: _horizontal,
                thumbVisibility: true,
                child: SingleChildScrollView(
                  controller: _horizontal,
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minWidth: math.max(0, constraints.maxWidth),
                    ),
                    child: DataTable(
                      showCheckboxColumn: false,
                      headingRowColor: WidgetStatePropertyAll(
                        theme.colorScheme.surfaceContainerLow,
                      ),
                      headingTextStyle: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: .6,
                      ),
                      dataRowMinHeight: 54,
                      dataRowMaxHeight: 66,
                      horizontalMargin: 20,
                      columnSpacing: 24,
                      columns: [
                        for (final column in widget.columns)
                          DataColumn(label: Text(column.title.toUpperCase())),
                      ],
                      rows: [
                        for (final row in widget.rows)
                          DataRow(
                            onSelectChanged: widget.onOpen == null
                                ? null
                                : (_) => widget.onOpen!(row),
                            cells: [
                              for (final column in widget.columns)
                                DataCell(column.cell(row)),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (widget.footer != null)
            DecoratedBox(
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLow,
                border: Border(
                  top: BorderSide(color: theme.colorScheme.outlineVariant),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: widget.footer,
              ),
            ),
        ],
      ),
    );
  }
}

class RecordIdentity extends StatelessWidget {
  const RecordIdentity({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
  });
  final Widget leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      leading,
      const SizedBox(width: 11),
      Flexible(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            if (subtitle != null)
              Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
      ),
      if (trailing != null) ...[const SizedBox(width: 8), trailing!],
    ],
  );
}
