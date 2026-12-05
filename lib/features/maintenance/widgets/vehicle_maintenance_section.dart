import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/features/maintenance/models/maintenance_query_params.dart';
import 'package:frontend/features/maintenance/models/maintenance_record.dart';
import 'package:frontend/features/maintenance/providers/maintenance_providers.dart';
import 'package:frontend/features/maintenance/widgets/delete_maintenance_dialog.dart';
import 'package:frontend/features/maintenance/widgets/maintenance_detail_dialog.dart';
import 'package:frontend/features/maintenance/widgets/maintenance_form.dart';
import 'package:frontend/shared/widgets/app_pagination_bar.dart';
import 'package:frontend/shared/widgets/app_state_views.dart';

class VehicleMaintenanceSection extends ConsumerWidget {
  final int vehicleId;
  final String vehicleNumber;

  const VehicleMaintenanceSection({
    super.key,
    required this.vehicleId,
    required this.vehicleNumber,
  });

  void _openAddDialog(BuildContext context) {
    showShadDialog<MaintenanceRecord?>(
      context: context,
      builder: (_) => MaintenanceFormDialog(
        vehicleId: vehicleId,
        vehicleNumber: vehicleNumber,
      ),
    );
  }

  void _openEditDialog(BuildContext context, MaintenanceRecord record) {
    showShadDialog<MaintenanceRecord?>(
      context: context,
      builder: (_) => MaintenanceFormDialog(
        vehicleId: vehicleId,
        vehicleNumber: vehicleNumber,
        initialRecord: record,
      ),
    );
  }

  void _openDetailDialog(
    BuildContext context,
    WidgetRef ref,
    MaintenanceRecord record,
    int currentPageItemsCount,
  ) {
    showShadDialog<void>(
      context: context,
      builder: (_) => MaintenanceDetailDialog(
        recordId: record.id,
        onEdit: (latest) => _openEditDialog(context, latest),
        onDelete: (latest) =>
            _openDeleteDialog(context, ref, latest, currentPageItemsCount),
      ),
    );
  }

  Future<void> _openDeleteDialog(
    BuildContext context,
    WidgetRef ref,
    MaintenanceRecord record,
    int currentPageItemsCount,
  ) async {
    final deleted = await showShadDialog<bool>(
      context: context,
      builder: (_) => DeleteMaintenanceDialog(record: record),
    );

    if (deleted == true) {
      final params = ref.read(maintenanceQueryParamsProvider(vehicleId));
      if (currentPageItemsCount == 1 && params.page > 0) {
        ref.read(maintenanceQueryParamsProvider(vehicleId).notifier).state =
            params.copyWith(page: params.page - 1);
      }
    }
  }

  void _onSortChanged(WidgetRef ref, String column, String direction) {
    final current = ref.read(maintenanceQueryParamsProvider(vehicleId));
    ref.read(maintenanceQueryParamsProvider(vehicleId).notifier).state = current
        .copyWith(sortBy: column, direction: direction, page: 0);
  }

  void _onPresetSelected(WidgetRef ref, MaintenanceSortPreset? preset) {
    if (preset == null) return;
    _onSortChanged(ref, preset.sortBy, preset.direction);
  }

  void _onPageChanged(WidgetRef ref, int newPage) {
    final current = ref.read(maintenanceQueryParamsProvider(vehicleId));
    ref.read(maintenanceQueryParamsProvider(vehicleId).notifier).state = current
        .copyWith(page: newPage);
  }

  void _onPageSizeChanged(WidgetRef ref, int newSize) {
    final current = ref.read(maintenanceQueryParamsProvider(vehicleId));
    ref.read(maintenanceQueryParamsProvider(vehicleId).notifier).state = current
        .copyWith(size: newSize, page: 0);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final params = ref.watch(maintenanceQueryParamsProvider(vehicleId));
    final historyAsync = ref.watch(
      vehicleMaintenanceHistoryProvider(vehicleId),
    );
    final activePreset = MaintenanceSortPreset.fromSort(
      params.sortBy,
      params.direction,
    );

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colorScheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 640;
                final titleBlock = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Maintenance History',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.foreground,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Service logs, repair costs, workshops, and parts vendors.',
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.mutedForeground,
                      ),
                    ),
                  ],
                );

                final actions = Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 185,
                      child: ShadSelect<MaintenanceSortPreset>(
                        initialValue: activePreset,
                        placeholder: const Text('Sort records'),
                        selectedOptionBuilder: (context, value) => Text(
                          value.label,
                          style: const TextStyle(fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                        onChanged: (preset) => _onPresetSelected(ref, preset),
                        options: MaintenanceSortPreset.values
                            .map(
                              (preset) => ShadOption<MaintenanceSortPreset>(
                                value: preset,
                                child: Text(
                                  preset.label,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    ShadButton.outline(
                      size: ShadButtonSize.sm,
                      onPressed: () => ref.invalidate(
                        vehicleMaintenanceHistoryProvider(vehicleId),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.refreshCw, size: 14),
                          SizedBox(width: 6),
                          Text('Refresh'),
                        ],
                      ),
                    ),
                    ShadButton(
                      size: ShadButtonSize.sm,
                      onPressed: () => _openAddDialog(context),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.plus, size: 14),
                          SizedBox(width: 6),
                          Text('Add Maintenance'),
                        ],
                      ),
                    ),
                  ],
                );

                if (isCompact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [titleBlock, const SizedBox(height: 12), actions],
                  );
                }

                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: titleBlock),
                    const SizedBox(width: 12),
                    actions,
                  ],
                );
              },
            ),
          ),
          Divider(height: 1, thickness: 1, color: colorScheme.border),
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(8),
            ),
            child: historyAsync.when(
              loading: () => const AppLoadingState(
                message: 'Loading maintenance history...',
              ),
              error: (error, _) => AppErrorState(
                title: 'Failed to load maintenance history',
                message: error.toString(),
                onRetry: () => ref.invalidate(
                  vehicleMaintenanceHistoryProvider(vehicleId),
                ),
              ),
              data: (pageResponse) {
                if (pageResponse.totalElements == 0) {
                  return AppEmptyState(
                    icon: LucideIcons.wrench,
                    title: 'No maintenance records yet',
                    description: 'Log servicing, repairs, parts replacements, and costs for this vehicle.',
                    actionLabel: 'Add Maintenance',
                    actionIcon: LucideIcons.plus,
                    onAction: () => _openAddDialog(context),
                  );
                }

                final pageSpend = pageResponse.content.fold<double>(
                  0,
                  (sum, record) => sum + record.cost,
                );

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _MaintenanceSummaryStrip(
                      totalRecords: pageResponse.totalElements,
                      pageSpend: pageSpend,
                    ),
                    Divider(height: 1, thickness: 1, color: colorScheme.border),
                    _MaintenanceTable(
                      records: pageResponse.content,
                      sortBy: params.sortBy,
                      sortDirection: params.direction,
                      onSort: (col, dir) => _onSortChanged(ref, col, dir),
                      onView: (record) => _openDetailDialog(
                        context,
                        ref,
                        record,
                        pageResponse.content.length,
                      ),
                      onEdit: (record) => _openEditDialog(context, record),
                      onDelete: (record) => _openDeleteDialog(
                        context,
                        ref,
                        record,
                        pageResponse.content.length,
                      ),
                    ),
                    AppPaginationBar(
                      currentPage: pageResponse.page,
                      totalPages: pageResponse.totalPages,
                      totalItems: pageResponse.totalElements,
                      pageSize: pageResponse.size,
                      itemLabel: 'records',
                      onPageChanged: (p) => _onPageChanged(ref, p),
                      onPageSizeChanged: (s) => _onPageSizeChanged(ref, s),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MaintenanceSummaryStrip extends StatelessWidget {
  final int totalRecords;
  final double pageSpend;

  const _MaintenanceSummaryStrip({
    required this.totalRecords,
    required this.pageSpend,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        children: [
          _InfoChip(
            label:
                '$totalRecords ${totalRecords == 1 ? 'Total Record' : 'Total Records'}',
            bg: colorScheme.secondary,
            fg: colorScheme.foreground,
            border: colorScheme.border,
          ),
          _InfoChip(
            label: 'Page Spend: ${formatMaintenanceCost(pageSpend)}',
            bg: const Color(0xFFEFF6FF),
            fg: const Color(0xFF1E40AF),
            border: const Color(0xFFBFDBFE),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  final Color border;

  const _InfoChip({
    required this.label,
    required this.bg,
    required this.fg,
    required this.border,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}

class _MaintenanceTable extends StatelessWidget {
  final List<MaintenanceRecord> records;
  final String sortBy;
  final String sortDirection;
  final void Function(String column, String direction) onSort;
  final ValueChanged<MaintenanceRecord> onView;
  final ValueChanged<MaintenanceRecord> onEdit;
  final ValueChanged<MaintenanceRecord> onDelete;

  const _MaintenanceTable({
    required this.records,
    required this.sortBy,
    required this.sortDirection,
    required this.onSort,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
  });

  void _handleSort(String column) {
    if (sortBy == column) {
      final nextDir = sortDirection.toUpperCase() == 'ASC' ? 'DESC' : 'ASC';
      onSort(column, nextDir);
    } else {
      final defaultDir = (column == 'maintenanceDate' || column == 'cost')
          ? 'DESC'
          : 'ASC';
      onSort(column, defaultDir);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final dateFormat = DateFormat('MMM d, yyyy');

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 680) {
          return Column(
            children: [
              for (final record in records)
                _MaintenanceMobileCard(
                  record: record,
                  onView: () => onView(record),
                  onEdit: () => onEdit(record),
                  onDelete: () => onDelete(record),
                ),
            ],
          );
        }

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(
                colorScheme.muted.withAlpha(80),
              ),
              dividerThickness: 1,
              horizontalMargin: 20,
              columnSpacing: 24,
              dataRowMinHeight: 54,
              dataRowMaxHeight: 58,
              headingRowHeight: 42,
              columns: [
                _buildColumn('Date', colorScheme, sortField: 'maintenanceDate'),
                _buildColumn(
                  'Maintenance Type',
                  colorScheme,
                  sortField: 'maintenanceType',
                ),
                _buildColumn('Workshop', colorScheme, sortField: 'workshop'),
                _buildColumn('Vendor', colorScheme, sortField: 'vendor'),
                _buildColumn('Cost', colorScheme, sortField: 'cost'),
                _buildColumn('Actions', colorScheme),
              ],
              rows: records.map((record) {
                final hasNotes =
                    record.notes != null && record.notes!.trim().isNotEmpty;

                return DataRow(
                  cells: [
                    DataCell(
                      Text(
                        record.maintenanceDate != null
                            ? dateFormat.format(record.maintenanceDate!)
                            : '—',
                        style: TextStyle(
                          fontSize: 13,
                          color: colorScheme.foreground,
                        ),
                      ),
                    ),
                    DataCell(
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 220),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              record.maintenanceType,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: colorScheme.foreground,
                              ),
                            ),
                            if (hasNotes)
                              Text(
                                record.notes!.trim(),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: colorScheme.mutedForeground,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    DataCell(
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 180),
                        child: Text(
                          record.workshop != null &&
                                  record.workshop!.trim().isNotEmpty
                              ? record.workshop!.trim()
                              : '—',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color:
                                record.workshop != null &&
                                    record.workshop!.trim().isNotEmpty
                                ? colorScheme.foreground
                                : colorScheme.mutedForeground,
                          ),
                        ),
                      ),
                    ),
                    DataCell(
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 160),
                        child: Text(
                          record.vendor != null &&
                                  record.vendor!.trim().isNotEmpty
                              ? record.vendor!.trim()
                              : '—',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color:
                                record.vendor != null &&
                                    record.vendor!.trim().isNotEmpty
                                ? colorScheme.foreground
                                : colorScheme.mutedForeground,
                          ),
                        ),
                      ),
                    ),
                    DataCell(
                      Text(
                        record.formattedCost,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.foreground,
                        ),
                      ),
                    ),
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ShadTooltip(
                            builder: (_) => const Text('View details'),
                            child: ShadButton.ghost(
                              size: ShadButtonSize.sm,
                              onPressed: () => onView(record),
                              child: const Icon(LucideIcons.eye, size: 16),
                            ),
                          ),
                          ShadTooltip(
                            builder: (_) => const Text('Edit record'),
                            child: ShadButton.ghost(
                              size: ShadButtonSize.sm,
                              onPressed: () => onEdit(record),
                              child: const Icon(LucideIcons.pencil, size: 16),
                            ),
                          ),
                          ShadTooltip(
                            builder: (_) => const Text('Delete record'),
                            child: ShadButton.ghost(
                              size: ShadButtonSize.sm,
                              onPressed: () => onDelete(record),
                              child: const Icon(
                                LucideIcons.trash2,
                                size: 16,
                                color: Color(0xFFDC2626),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }

  DataColumn _buildColumn(
    String label,
    ShadColorScheme colorScheme, {
    String? sortField,
  }) {
    final isSorted = sortField != null && sortBy == sortField;

    return DataColumn(
      onSort: sortField != null ? (_, _) => _handleSort(sortField) : null,
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isSorted
                  ? colorScheme.foreground
                  : colorScheme.mutedForeground,
              letterSpacing: 0.2,
            ),
          ),
          if (sortField != null && isSorted) ...[
            const SizedBox(width: 4),
            Icon(
              sortDirection.toUpperCase() == 'ASC'
                  ? LucideIcons.arrowUp
                  : LucideIcons.arrowDown,
              size: 13,
              color: colorScheme.foreground,
            ),
          ],
        ],
      ),
    );
  }
}

class _MaintenanceMobileCard extends StatelessWidget {
  final MaintenanceRecord record;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MaintenanceMobileCard({
    required this.record,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;
    final date = record.maintenanceDate == null
        ? '—'
        : DateFormat('MMM d, yyyy').format(record.maintenanceDate!);
    final providers = [
      if (record.workshop != null && record.workshop!.trim().isNotEmpty)
        record.workshop!.trim(),
      if (record.vendor != null && record.vendor!.trim().isNotEmpty)
        record.vendor!.trim(),
    ].join(' · ');

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.card,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  record.maintenanceType,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: colors.foreground,
                  ),
                ),
              ),
              Text(
                record.formattedCost,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: colors.foreground,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            date,
            style: TextStyle(fontSize: 12, color: colors.mutedForeground),
          ),
          if (providers.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              providers,
              style: TextStyle(fontSize: 12, color: colors.mutedForeground),
            ),
          ],
          if (record.notes != null && record.notes!.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              record.notes!.trim(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: colors.foreground),
            ),
          ],
          const SizedBox(height: 8),
          const Divider(height: 1),
          Align(
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _MaintenanceActionButton(
                  label: 'View details',
                  icon: LucideIcons.eye,
                  onPressed: onView,
                ),
                _MaintenanceActionButton(
                  label: 'Edit record',
                  icon: LucideIcons.pencil,
                  onPressed: onEdit,
                ),
                _MaintenanceActionButton(
                  label: 'Delete record',
                  icon: LucideIcons.trash2,
                  color: colors.destructive,
                  onPressed: onDelete,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MaintenanceActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color? color;
  final VoidCallback onPressed;

  const _MaintenanceActionButton({
    required this.label,
    required this.icon,
    this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ShadTooltip(
      builder: (_) => Text(label),
      child: ShadButton.ghost(
        size: ShadButtonSize.sm,
        onPressed: onPressed,
        child: Icon(icon, size: 16, color: color),
      ),
    );
  }
}
