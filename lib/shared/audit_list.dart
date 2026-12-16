import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/shimmer.dart';
import '../core/widgets.dart';
import 'admin_repository.dart';

class AuditList<T> extends ConsumerStatefulWidget {
  const AuditList({
    super.key,
    required this.source,
    required this.columns,
    required this.searchHint,
    required this.matches,
    required this.onOpen,
    required this.errorTitle,
    required this.emptyTitle,
    required this.emptyMessage,
    this.categoryOf,
    this.onRefresh,
  });

  final FutureProvider<RecordPage<T>> Function(PageCursor? cursor) source;
  final List<PortalColumn<T>> columns;
  final String searchHint;
  final bool Function(T record, String search) matches;
  final ValueChanged<T> onOpen;
  final String errorTitle;
  final String emptyTitle;
  final String emptyMessage;
  final String Function(T record)? categoryOf;
  final VoidCallback? onRefresh;

  @override
  ConsumerState<AuditList<T>> createState() => _AuditListState<T>();
}

class _AuditListState<T> extends ConsumerState<AuditList<T>> {
  final _history = <PageCursor?>[null];
  String _search = '';
  String? _category;

  void _refresh() {
    widget.onRefresh?.call();
    ref.invalidate(widget.source(null));
    setState(() => _history.removeRange(1, _history.length));
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.source(_history.last);
    final result = ref.watch(provider);
    final readCategory = widget.categoryOf;
    final categories = <String>{
      ?_category,
      if (readCategory != null) ...?result.asData?.value.rows.map(readCategory),
    }.toList()..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final search = SizedBox(
              width: constraints.maxWidth < 560 ? constraints.maxWidth : 320,
              child: TextField(
                onChanged: (value) => setState(() => _search = value),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  prefixIcon: const Icon(LucideIcons.search, size: 17),
                  labelText: 'Search',
                  hintText: widget.searchHint,
                ),
              ),
            );
            final actions = Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (readCategory != null)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 202),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        contentPadding: EdgeInsets.symmetric(horizontal: 12),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String?>(
                          value: _category,
                          isDense: false,
                          isExpanded: true,
                          items: [
                            const DropdownMenuItem(
                              child: Text('Category: All'),
                            ),
                            for (final category in categories)
                              DropdownMenuItem(
                                value: category,
                                child: Text(
                                  category,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (value) =>
                              setState(() => _category = value),
                        ),
                      ),
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: result.isLoading ? null : _refresh,
                  icon: const Icon(LucideIcons.refreshCw, size: 15),
                  label: const Text('Refresh'),
                ),
              ],
            );
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: constraints.maxWidth >= 680
                  ? WrapAlignment.spaceBetween
                  : WrapAlignment.start,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [search, actions],
            );
          },
        ),
        const SizedBox(height: 20),
        QueryView(
          value: result,
          loading: 'Loading records…',
          loadingBuilder: (_) => TableShimmer(
            columns: widget.columns.length,
            label: 'Loading records…',
          ),
          errorTitle: widget.errorTitle,
          retry: () => ref.invalidate(provider),
          builder: (page) {
            final next = page.next;
            final filtered = page.rows
                .where(
                  (row) =>
                      widget.matches(row, _search) &&
                      (_category == null ||
                          readCategory?.call(row) == _category),
                )
                .toList(growable: false);
            return PortalTable(
              columns: widget.columns,
              rows: filtered,
              onOpen: widget.onOpen,
              emptyTitle: widget.emptyTitle,
              emptyMessage: widget.emptyMessage,
              footer: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 14,
                runSpacing: 6,
                children: [
                  Text(
                    'Page ${_history.length}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _history.length <= 1
                            ? null
                            : () => setState(_history.removeLast),
                        icon: const Icon(LucideIcons.chevronLeft, size: 15),
                        label: const Text('Previous'),
                      ),
                      OutlinedButton.icon(
                        onPressed: next == null
                            ? null
                            : () => setState(() => _history.add(next)),
                        icon: const Icon(LucideIcons.chevronRight, size: 15),
                        iconAlignment: IconAlignment.end,
                        label: const Text('Next'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
