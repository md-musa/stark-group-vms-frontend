import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/features/dashboard/models/maintenance_summary.dart';
import 'package:frontend/features/dashboard/widgets/dashboard_section_card.dart';
import 'package:frontend/shared/widgets/app_state_views.dart';

class RecentMaintenanceSection extends StatelessWidget {
  final AsyncValue<MaintenanceSummary> maintenanceAsync;
  final VoidCallback onRetry;

  const RecentMaintenanceSection({
    super.key,
    required this.maintenanceAsync,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardSectionCard(
      title: 'Recent Maintenance',
      subtitle: 'Latest 5 maintenance activities across the fleet.',
      contentPadding: EdgeInsets.zero,
      child: DashboardAsyncSection<MaintenanceSummary>(
        value: maintenanceAsync,
        loadingMessage: 'Loading recent maintenance...',
        errorTitle: 'Failed to load recent maintenance',
        onRetry: onRetry,
        dataBuilder: (summary) {
          if (summary.recentRecords.isEmpty) {
            return const AppEmptyState(
              icon: LucideIcons.wrench,
              title: 'No maintenance records yet',
              description: 'Maintenance records logged for fleet vehicles will appear here.',
            );
          }

          return _RecentMaintenanceTable(
            records: summary.recentRecords.take(5).toList(),
          );
        },
      ),
    );
  }
}

class _RecentMaintenanceTable extends StatelessWidget {
  final List<RecentMaintenanceRecord> records;

  const _RecentMaintenanceTable({required this.records});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final dateFormat = DateFormat('MMM d, yyyy');
    final costFormat = NumberFormat('#,##0.00', 'en_US');

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 680) {
          return Column(
            children: [
              for (final record in records)
                _RecentMaintenanceCard(record: record),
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
              dataRowMinHeight: 52,
              dataRowMaxHeight: 56,
              headingRowHeight: 42,
              columns: [
                _buildColumn('Vehicle', colorScheme),
                _buildColumn('Maintenance Type', colorScheme),
                _buildColumn('Workshop / Vendor', colorScheme),
                _buildColumn('Date', colorScheme),
                _buildColumn('Cost', colorScheme),
              ],
              rows: records.map((record) {
                final providerLabel = [
                  if (record.workshop != null &&
                      record.workshop!.trim().isNotEmpty)
                    record.workshop!.trim(),
                  if (record.vendor != null && record.vendor!.trim().isNotEmpty)
                    record.vendor!.trim(),
                ].join(' • ');

                return DataRow(
                  cells: [
                    DataCell(
                      Text(
                        record.vehicleNumber.isNotEmpty
                            ? record.vehicleNumber
                            : 'Vehicle #${record.vehicleId}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.foreground,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                    DataCell(
                      Text(
                        record.maintenanceType,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: colorScheme.foreground,
                        ),
                      ),
                    ),
                    DataCell(
                      Text(
                        providerLabel.isNotEmpty ? providerLabel : '—',
                        style: TextStyle(
                          fontSize: 13,
                          color: providerLabel.isNotEmpty
                              ? colorScheme.foreground
                              : colorScheme.mutedForeground,
                        ),
                      ),
                    ),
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
                      Text(
                        'BDT ${costFormat.format(record.cost)}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.foreground,
                        ),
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

  DataColumn _buildColumn(String label, ShadColorScheme colorScheme) {
    return DataColumn(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: colorScheme.mutedForeground,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class _RecentMaintenanceCard extends StatelessWidget {
  final RecentMaintenanceRecord record;

  const _RecentMaintenanceCard({required this.record});

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;
    final dateFormat = DateFormat('MMM d, yyyy');
    final costFormat = NumberFormat('#,##0.00', 'en_US');
    final vehicle = record.vehicleNumber.isNotEmpty
        ? record.vehicleNumber
        : 'Vehicle #${record.vehicleId}';
    final provider = [
      if (record.workshop != null && record.workshop!.trim().isNotEmpty)
        record.workshop!.trim(),
      if (record.vendor != null && record.vendor!.trim().isNotEmpty)
        record.vendor!.trim(),
    ].join(' • ');

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.background,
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
                  vehicle,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: colors.foreground,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              Text(
                'BDT ${costFormat.format(record.cost)}',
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
            record.maintenanceType,
            style: TextStyle(fontSize: 13, color: colors.foreground),
          ),
          if (provider.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              provider,
              style: TextStyle(fontSize: 12, color: colors.mutedForeground),
            ),
          ],
          if (record.maintenanceDate != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  LucideIcons.calendar,
                  size: 13,
                  color: colors.mutedForeground,
                ),
                const SizedBox(width: 6),
                Text(
                  dateFormat.format(record.maintenanceDate!),
                  style: TextStyle(fontSize: 12, color: colors.mutedForeground),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
