import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/features/drivers/models/driver.dart';
import 'package:frontend/features/drivers/providers/driver_providers.dart';
import 'package:frontend/features/drivers/widgets/delete_driver_dialog.dart';
import 'package:frontend/features/drivers/widgets/driver_status_badge.dart';
import 'package:frontend/shared/widgets/app_state_views.dart';

class DriverDetailScreen extends ConsumerWidget {
  final int? driverId;

  const DriverDetailScreen({super.key, required this.driverId});

  Future<void> _handleDelete(BuildContext context, Driver driver) async {
    final deleted = await showShadDialog<bool>(
      context: context,
      builder: (dialogContext) => DeleteDriverDialog(driver: driver),
    );

    if (deleted == true && context.mounted) {
      context.go('/drivers');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (driverId == null) {
      return AppErrorState(
        title: 'Invalid Driver ID',
        message: 'The requested driver ID is not valid.',
        onRetry: () => context.go('/drivers'),
      );
    }

    final driverAsync = ref.watch(driverDetailProvider(driverId!));
    final breakpoint = context.breakpoint;
    final isDesktop = breakpoint >= ShadBreakpointLG(1024);

    return driverAsync.when(
      loading: () =>
          const AppLoadingState(message: 'Loading driver details...'),
      error: (error, _) => AppErrorState(
        title: 'Failed to load driver details',
        message: error.toString(),
        onRetry: () => ref.invalidate(driverDetailProvider(driverId!)),
      ),
      data: (driver) => SingleChildScrollView(
        padding: EdgeInsets.all(isDesktop ? 28 : 16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildBreadcrumb(context, driver),
                const SizedBox(height: 12),
                _buildHeader(context, ref, driver, isDesktop),
                const SizedBox(height: 24),
                _buildDetailSections(context, driver, isDesktop),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBreadcrumb(BuildContext context, Driver driver) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    return Row(
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: () => context.go('/drivers'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  LucideIcons.arrowLeft,
                  size: 14,
                  color: colorScheme.mutedForeground,
                ),
                const SizedBox(width: 6),
                Text(
                  'Drivers',
                  style: TextStyle(
                    fontSize: 13,
                    color: colorScheme.mutedForeground,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            '/',
            style: TextStyle(
              fontSize: 13,
              color: colorScheme.mutedForeground.withAlpha(120),
            ),
          ),
        ),
        Flexible(
          child: Text(
            driver.name,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              color: colorScheme.foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(
    BuildContext context,
    WidgetRef ref,
    Driver driver,
    bool isDesktop,
  ) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    final titleBlock = Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: colorScheme.secondary,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            LucideIcons.user,
            size: 22,
            color: colorScheme.foreground,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    driver.name,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.foreground,
                      letterSpacing: -0.5,
                    ),
                  ),
                  DriverStatusBadge(status: driver.status),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'License ${driver.licenseNumber.toUpperCase()}',
                style: TextStyle(
                  fontSize: 13,
                  color: colorScheme.mutedForeground,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final actions = Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        ShadButton.outline(
          size: ShadButtonSize.sm,
          onPressed: () => ref.invalidate(driverDetailProvider(driver.id)),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.refreshCw, size: 14),
              SizedBox(width: 6),
              Text('Refresh'),
            ],
          ),
        ),
        ShadButton.outline(
          size: ShadButtonSize.sm,
          onPressed: () =>
              context.go('/drivers/${driver.id}/edit', extra: driver),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.pencil, size: 14),
              SizedBox(width: 6),
              Text('Edit'),
            ],
          ),
        ),
        ShadButton.destructive(
          size: ShadButtonSize.sm,
          onPressed: () => _handleDelete(context, driver),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.trash2, size: 14),
              SizedBox(width: 6),
              Text('Delete'),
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
          actions,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [titleBlock, const SizedBox(height: 14), actions],
    );
  }

  Widget _buildDetailSections(
    BuildContext context,
    Driver driver,
    bool isDesktop,
  ) {
    final dateFormat = DateFormat('MMM d, yyyy');
    final dateTimeFormat = DateFormat('MMM d, yyyy • h:mm a');

    final contactCard = _InfoCard(
      title: 'Contact Information',
      icon: LucideIcons.phone,
      rows: [
        _InfoItem(label: 'Phone', value: driver.phone),
        _InfoItem(
          label: 'Email',
          value: driver.email != null && driver.email!.isNotEmpty
              ? driver.email!
              : 'Not provided',
          muted: driver.email == null || driver.email!.isEmpty,
        ),
        _InfoItem(
          label: 'Address',
          value: driver.address != null && driver.address!.isNotEmpty
              ? driver.address!
              : 'Not provided',
          muted: driver.address == null || driver.address!.isEmpty,
        ),
      ],
    );

    final licenseCard = _InfoCard(
      title: 'License & Record',
      icon: LucideIcons.idCard,
      rows: [
        _InfoItem(
          label: 'License Number',
          value: driver.licenseNumber.toUpperCase(),
          monospace: true,
        ),
        _InfoItem(
          label: 'License Expiry',
          value: driver.licenseExpiryDate != null
              ? dateFormat.format(driver.licenseExpiryDate!)
              : 'Not provided',
          muted: driver.licenseExpiryDate == null,
          badge: _buildExpiryTag(driver.licenseExpiryDate),
        ),
        _InfoItem(
          label: 'Created At',
          value: driver.createdAt != null
              ? dateTimeFormat.format(driver.createdAt!)
              : '—',
          muted: driver.createdAt == null,
        ),
        _InfoItem(
          label: 'Last Updated',
          value: driver.updatedAt != null
              ? dateTimeFormat.format(driver.updatedAt!)
              : '—',
          muted: driver.updatedAt == null,
        ),
      ],
    );

    if (isDesktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: contactCard),
          const SizedBox(width: 16),
          Expanded(child: licenseCard),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [contactCard, const SizedBox(height: 16), licenseCard],
    );
  }

  Widget? _buildExpiryTag(DateTime? expiryDate) {
    if (expiryDate == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expiry = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);

    final (label, bg, fg, border) = expiry.isBefore(today)
        ? (
            'Expired',
            const Color(0xFFFEF2F2),
            const Color(0xFFDC2626),
            const Color(0xFFFCA5A5),
          )
        : !expiry.isAfter(today.add(const Duration(days: 30)))
        ? (
            'Expiring Soon',
            const Color(0xFFFFFBEB),
            const Color(0xFF92400E),
            const Color(0xFFFDE68A),
          )
        : (
            'Valid',
            const Color(0xFFF0FDF4),
            const Color(0xFF166534),
            const Color(0xFFBBF7D0),
          );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<_InfoItem> rows;

  const _InfoCard({
    required this.title,
    required this.icon,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colorScheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: colorScheme.foreground),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.foreground,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, thickness: 1, color: colorScheme.border),
          const SizedBox(height: 14),
          ...rows.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 130,
                    child: Text(
                      item.label,
                      style: TextStyle(
                        fontSize: 13,
                        color: colorScheme.mutedForeground,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          item.value,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            fontFamily: item.monospace ? 'monospace' : null,
                            color: item.muted
                                ? colorScheme.mutedForeground
                                : colorScheme.foreground,
                          ),
                        ),
                        if (item.badge != null) item.badge!,
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoItem {
  final String label;
  final String value;
  final bool muted;
  final bool monospace;
  final Widget? badge;

  const _InfoItem({
    required this.label,
    required this.value,
    this.muted = false,
    this.monospace = false,
    this.badge,
  });
}
