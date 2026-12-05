import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/features/dashboard/models/dashboard_summary.dart';
import 'package:frontend/features/dashboard/models/document_expiry_summary.dart';
import 'package:frontend/features/dashboard/models/maintenance_summary.dart';
import 'package:frontend/features/dashboard/providers/dashboard_providers.dart';
import 'package:frontend/features/dashboard/widgets/dashboard_section_card.dart';
import 'package:frontend/features/dashboard/widgets/dashboard_stat_card.dart';
import 'package:frontend/features/dashboard/widgets/dashboard_distribution_chart.dart';
import 'package:frontend/features/dashboard/widgets/recent_maintenance_section.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  void _refreshAll(WidgetRef ref) {
    ref.invalidate(dashboardSummaryProvider);
    ref.invalidate(documentExpirySummaryProvider);
    ref.invalidate(maintenanceSummaryProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final breakpoint = context.breakpoint;
    final isDesktop = breakpoint >= ShadBreakpointLG(1024);

    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final expiryAsync = ref.watch(documentExpirySummaryProvider);
    final maintenanceAsync = ref.watch(maintenanceSummaryProvider);

    return SingleChildScrollView(
      padding: EdgeInsets.all(isDesktop ? 28 : 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const gap = 16.0;
          final width = constraints.maxWidth;
          final sectionWidth = width >= 760 ? (width - gap) / 2 : width;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(context, ref, isDesktop),
              const SizedBox(height: 22),
              Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  SizedBox(
                    width: sectionWidth,
                    child: _FleetOverviewSection(
                      summaryAsync: summaryAsync,
                      onRetry: () => ref.invalidate(dashboardSummaryProvider),
                    ),
                  ),
                  SizedBox(
                    width: sectionWidth,
                    child: _DriversOverviewSection(
                      summaryAsync: summaryAsync,
                      onRetry: () => ref.invalidate(dashboardSummaryProvider),
                    ),
                  ),
                  SizedBox(
                    width: sectionWidth,
                    child: _DocumentExpirySection(
                      expiryAsync: expiryAsync,
                      onRetry: () =>
                          ref.invalidate(documentExpirySummaryProvider),
                    ),
                  ),
                  SizedBox(
                    width: sectionWidth,
                    child: _MaintenanceOverviewSection(
                      maintenanceAsync: maintenanceAsync,
                      onRetry: () => ref.invalidate(maintenanceSummaryProvider),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: gap),
              RecentMaintenanceSection(
                maintenanceAsync: maintenanceAsync,
                onRetry: () => ref.invalidate(maintenanceSummaryProvider),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context, WidgetRef ref, bool isDesktop) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Dashboard',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: colorScheme.foreground,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Overview of fleet status, drivers, document compliance, and maintenance.',
          style: TextStyle(fontSize: 14, color: colorScheme.mutedForeground),
        ),
      ],
    );

    final actionBlock = Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        ShadButton.outline(
          size: ShadButtonSize.sm,
          onPressed: () => _refreshAll(ref),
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
          onPressed: () => context.go('/vehicles'),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.car, size: 16),
              SizedBox(width: 6),
              Text('View Vehicles'),
            ],
          ),
        ),
      ],
    );

    if (isDesktop) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: titleBlock),
          const SizedBox(width: 16),
          actionBlock,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [titleBlock, const SizedBox(height: 14), actionBlock],
    );
  }
}

class _FleetOverviewSection extends StatelessWidget {
  final AsyncValue<DashboardSummary> summaryAsync;
  final VoidCallback onRetry;

  const _FleetOverviewSection({
    required this.summaryAsync,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardSectionCard(
      title: 'Fleet Overview',
      subtitle: 'Vehicle count broken down by operational status.',
      child: DashboardAsyncSection<DashboardSummary>(
        value: summaryAsync,
        loadingMessage: 'Loading fleet summary...',
        errorTitle: 'Failed to load fleet summary',
        onRetry: onRetry,
        dataBuilder: (summary) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DashboardStatsGrid(
                desktopColumns: 4,
                children: [
                  DashboardStatCard(
                    label: 'Total Vehicles',
                    value: '${summary.totalVehicles}',
                    icon: LucideIcons.car,
                    tone: DashboardStatTone.info,
                  ),
                  DashboardStatCard(
                    label: 'Active Vehicles',
                    value: '${summary.activeVehicles}',
                    icon: LucideIcons.circleCheck,
                    tone: DashboardStatTone.success,
                  ),
                  DashboardStatCard(
                    label: 'Under Maintenance',
                    value: '${summary.maintenanceVehicles}',
                    icon: LucideIcons.wrench,
                    tone: DashboardStatTone.warning,
                  ),
                  DashboardStatCard(
                    label: 'Inactive Vehicles',
                    value: '${summary.inactiveVehicles}',
                    icon: LucideIcons.circleAlert,
                    tone: DashboardStatTone.neutral,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              DashboardDistributionChart(
                centerLabel: 'Vehicles',
                data: [
                  DistributionDatum(
                    label: 'Active',
                    value: summary.activeVehicles,
                    color: const Color(0xFF16A34A),
                  ),
                  DistributionDatum(
                    label: 'Inactive',
                    value: summary.inactiveVehicles,
                    color: const Color(0xFF9CA3AF),
                  ),
                  DistributionDatum(
                    label: 'Maintenance',
                    value: summary.maintenanceVehicles,
                    color: const Color(0xFFF59E0B),
                  ),
                ],
              ),
              if (summary.totalVehicles == 0) ...[
                const SizedBox(height: 12),
                _EmptyHintBanner(
                  message: 'No vehicles registered in the fleet yet.',
                  actionLabel: 'Add Vehicle',
                  onAction: () => context.go('/vehicles/new'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _DriversOverviewSection extends StatelessWidget {
  final AsyncValue<DashboardSummary> summaryAsync;
  final VoidCallback onRetry;

  const _DriversOverviewSection({
    required this.summaryAsync,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardSectionCard(
      title: 'Drivers Overview',
      subtitle: 'Registered drivers and current availability.',
      child: DashboardAsyncSection<DashboardSummary>(
        value: summaryAsync,
        loadingMessage: 'Loading driver summary...',
        errorTitle: 'Failed to load driver summary',
        onRetry: onRetry,
        dataBuilder: (summary) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DashboardStatsGrid(
                desktopColumns: 3,
                children: [
                  DashboardStatCard(
                    label: 'Total Drivers',
                    value: '${summary.totalDrivers}',
                    icon: LucideIcons.users,
                    tone: DashboardStatTone.info,
                  ),
                  DashboardStatCard(
                    label: 'Active Drivers',
                    value: '${summary.activeDrivers}',
                    icon: LucideIcons.userCheck,
                    tone: DashboardStatTone.success,
                  ),
                  DashboardStatCard(
                    label: 'Inactive Drivers',
                    value: '${summary.inactiveDrivers}',
                    icon: LucideIcons.userX,
                    tone: DashboardStatTone.neutral,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              DashboardDistributionChart(
                centerLabel: 'Drivers',
                data: [
                  DistributionDatum(
                    label: 'Active',
                    value: summary.activeDrivers,
                    color: const Color(0xFF16A34A),
                  ),
                  DistributionDatum(
                    label: 'Inactive',
                    value: summary.inactiveDrivers,
                    color: const Color(0xFF9CA3AF),
                  ),
                ],
              ),
              if (summary.totalDrivers == 0) ...[
                const SizedBox(height: 12),
                const _EmptyHintBanner(
                  message: 'No drivers have been added yet.',
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _DocumentExpirySection extends StatelessWidget {
  final AsyncValue<DocumentExpirySummary> expiryAsync;
  final VoidCallback onRetry;

  const _DocumentExpirySection({
    required this.expiryAsync,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('MMM d, yyyy');
    final windowLabel = expiryAsync.maybeWhen(
      data: (data) => data.windowStartDate != null && data.windowEndDate != null
          ? '${dateFormat.format(data.windowStartDate!)} – ${dateFormat.format(data.windowEndDate!)}'
          : '${data.expiringWindowDays}-day window',
      orElse: () => null,
    );

    return DashboardSectionCard(
      title: 'Document Compliance',
      subtitle: 'Expiry status across tracked vehicle documents.',
      trailing: windowLabel != null ? _WindowBadge(label: windowLabel) : null,
      child: DashboardAsyncSection<DocumentExpirySummary>(
        value: expiryAsync,
        loadingMessage: 'Loading document expiry status...',
        errorTitle: 'Failed to load document expiry status',
        onRetry: onRetry,
        dataBuilder: (summary) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DashboardStatsGrid(
                desktopColumns: 3,
                children: [
                  DashboardStatCard(
                    label: 'Expired Documents',
                    value: '${summary.expiredDocuments}',
                    icon: LucideIcons.triangleAlert,
                    tone: summary.expiredDocuments > 0
                        ? DashboardStatTone.danger
                        : DashboardStatTone.neutral,
                    subtitle: 'Requires immediate renewal',
                  ),
                  DashboardStatCard(
                    label: 'Expiring Soon',
                    value: '${summary.expiringSoonDocuments}',
                    icon: LucideIcons.clock,
                    tone: summary.expiringSoonDocuments > 0
                        ? DashboardStatTone.warning
                        : DashboardStatTone.neutral,
                    subtitle: 'Within ${summary.expiringWindowDays} days',
                  ),
                  DashboardStatCard(
                    label: 'Valid Documents',
                    value: '${summary.validDocuments}',
                    icon: LucideIcons.fileCheck,
                    tone: DashboardStatTone.success,
                    subtitle:
                        '${summary.totalDocumentsWithExpiry} total with expiry',
                  ),
                ],
              ),
              const SizedBox(height: 20),
              DashboardDistributionChart(
                centerLabel: 'Documents',
                data: [
                  DistributionDatum(
                    label: 'Valid',
                    value: summary.validDocuments,
                    color: const Color(0xFF16A34A),
                  ),
                  DistributionDatum(
                    label: 'Expiring soon',
                    value: summary.expiringSoonDocuments,
                    color: const Color(0xFFF59E0B),
                  ),
                  DistributionDatum(
                    label: 'Expired',
                    value: summary.expiredDocuments,
                    color: const Color(0xFFDC2626),
                  ),
                ],
              ),
              if (summary.totalDocumentsWithExpiry == 0) ...[
                const SizedBox(height: 12),
                const _EmptyHintBanner(
                  message:
                      'No vehicle documents with expiry dates tracked yet.',
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _MaintenanceOverviewSection extends StatelessWidget {
  final AsyncValue<MaintenanceSummary> maintenanceAsync;
  final VoidCallback onRetry;

  const _MaintenanceOverviewSection({
    required this.maintenanceAsync,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final costFormat = NumberFormat('#,##0.00', 'en_US');
    final monthFormat = DateFormat('MMMM yyyy');

    return DashboardSectionCard(
      title: 'Maintenance Summary',
      subtitle: 'All-time and current-month maintenance volume and spend.',
      child: DashboardAsyncSection<MaintenanceSummary>(
        value: maintenanceAsync,
        loadingMessage: 'Loading maintenance summary...',
        errorTitle: 'Failed to load maintenance summary',
        onRetry: onRetry,
        dataBuilder: (summary) {
          final monthLabel = summary.currentMonthStart != null
              ? monthFormat.format(summary.currentMonthStart!)
              : 'Current month';

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DashboardStatsGrid(
                desktopColumns: 4,
                children: [
                  DashboardStatCard(
                    label: 'Total Records',
                    value: '${summary.totalRecords}',
                    icon: LucideIcons.wrench,
                    tone: DashboardStatTone.neutral,
                  ),
                  DashboardStatCard(
                    label: 'Total Cost',
                    value: 'BDT ${costFormat.format(summary.totalCost)}',
                    icon: LucideIcons.coins,
                    tone: DashboardStatTone.info,
                  ),
                  DashboardStatCard(
                    label: 'This Month Records',
                    value: '${summary.currentMonthRecords}',
                    icon: LucideIcons.calendar,
                    tone: DashboardStatTone.neutral,
                    subtitle: monthLabel,
                  ),
                  DashboardStatCard(
                    label: 'This Month Cost',
                    value: 'BDT ${costFormat.format(summary.currentMonthCost)}',
                    icon: LucideIcons.receipt,
                    tone: DashboardStatTone.info,
                    subtitle: monthLabel,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              MaintenancePeriodComparison(
                label: 'Record volume',
                totalLabel: 'all time',
                currentLabel: 'This month:',
                total: summary.totalRecords,
                current: summary.currentMonthRecords,
                formatValue: (value) => '$value records',
              ),
              const SizedBox(height: 16),
              MaintenancePeriodComparison(
                label: 'Maintenance cost',
                totalLabel: 'all time',
                currentLabel: 'This month:',
                total: summary.totalCost,
                current: summary.currentMonthCost,
                formatValue: (value) =>
                    'BDT ${costFormat.format(value.toDouble())}',
              ),
            ],
          );
        },
      ),
    );
  }
}

class _WindowBadge extends StatelessWidget {
  final String label;

  const _WindowBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colorScheme.secondary,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.border),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: colorScheme.mutedForeground,
        ),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _EmptyHintBanner extends StatelessWidget {
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _EmptyHintBanner({
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.muted.withAlpha(70),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: colorScheme.border),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.info, size: 14, color: colorScheme.mutedForeground),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12,
                color: colorScheme.mutedForeground,
              ),
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(width: 8),
            ShadButton.outline(
              size: ShadButtonSize.sm,
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}
