import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/core/network/api_exception.dart';
import 'package:frontend/features/dashboard/providers/dashboard_providers.dart';
import 'package:frontend/features/documents/providers/document_providers.dart';
import 'package:frontend/features/documents/widgets/vehicle_documents_section.dart';
import 'package:frontend/features/maintenance/providers/maintenance_providers.dart';
import 'package:frontend/features/maintenance/widgets/vehicle_maintenance_section.dart';
import 'package:frontend/features/vehicles/models/update_vehicle_status_request.dart';
import 'package:frontend/features/vehicles/models/vehicle.dart';
import 'package:frontend/features/vehicles/models/vehicle_enums.dart';
import 'package:frontend/features/vehicles/providers/vehicle_providers.dart';
import 'package:frontend/features/vehicles/repositories/vehicle_repository.dart';
import 'package:frontend/features/vehicles/widgets/assign_driver_dialog.dart';
import 'package:frontend/features/vehicles/widgets/vehicle_status_badge.dart';
import 'package:frontend/shared/widgets/app_state_views.dart';

class VehicleDetailScreen extends ConsumerWidget {
  final int? vehicleId;

  const VehicleDetailScreen({super.key, required this.vehicleId});

  void _openAssignDriverDialog(BuildContext context, Vehicle vehicle) {
    showShadDialog<Vehicle?>(
      context: context,
      builder: (_) => AssignDriverDialog(vehicle: vehicle),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (vehicleId == null) {
      return AppErrorState(
        title: 'Invalid Vehicle ID',
        message: 'The requested vehicle ID is not valid.',
        onRetry: () => context.go('/vehicles'),
      );
    }

    final vehicleAsync = ref.watch(vehicleDetailProvider(vehicleId!));
    final breakpoint = context.breakpoint;
    final isDesktop = breakpoint >= ShadBreakpointLG(1024);

    return vehicleAsync.when(
      loading: () =>
          const AppLoadingState(message: 'Loading vehicle details...'),
      error: (error, _) => AppErrorState(
        title: 'Failed to load vehicle details',
        message: error.toString(),
        onRetry: () => ref.invalidate(vehicleDetailProvider(vehicleId!)),
      ),
      data: (vehicle) => SingleChildScrollView(
        padding: EdgeInsets.all(isDesktop ? 28 : 16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildBreadcrumb(context, vehicle),
                const SizedBox(height: 12),
                _buildHeader(context, ref, vehicle, isDesktop),
                const SizedBox(height: 20),
                _buildSummaryCards(context, vehicle, isDesktop),
                const SizedBox(height: 20),
                VehicleDocumentsSection(
                  vehicleId: vehicle.id,
                  vehicleNumber: vehicle.vehicleNumber,
                ),
                const SizedBox(height: 20),
                VehicleMaintenanceSection(
                  vehicleId: vehicle.id,
                  vehicleNumber: vehicle.vehicleNumber,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBreadcrumb(BuildContext context, Vehicle vehicle) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    return Row(
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: () => context.go('/vehicles'),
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
                  'Vehicles',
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
            vehicle.vehicleNumber,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              color: colorScheme.foreground,
              fontWeight: FontWeight.w600,
              fontFamily: 'monospace',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(
    BuildContext context,
    WidgetRef ref,
    Vehicle vehicle,
    bool isDesktop,
  ) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              vehicle.vehicleNumber,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: colorScheme.foreground,
                letterSpacing: -0.5,
                fontFamily: 'monospace',
              ),
            ),
            VehicleStatusBadge(status: vehicle.status),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${vehicle.brandModel} • ${vehicle.vehicleType.label}',
          style: TextStyle(fontSize: 14, color: colorScheme.mutedForeground),
        ),
      ],
    );

    final actions = Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _VehicleStatusSelector(vehicle: vehicle),
        ShadButton.outline(
          size: ShadButtonSize.sm,
          onPressed: () {
            ref.invalidate(vehicleDetailProvider(vehicle.id));
            ref.invalidate(vehicleDocumentsProvider(vehicle.id));
            ref.invalidate(vehicleMaintenanceHistoryProvider(vehicle.id));
          },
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
              context.go('/vehicles/${vehicle.id}/edit', extra: vehicle),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.pencil, size: 14),
              SizedBox(width: 6),
              Text('Edit Vehicle'),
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

  Widget _buildSummaryCards(
    BuildContext context,
    Vehicle vehicle,
    bool isDesktop,
  ) {
    final specsCard = _DetailCard(
      title: 'Specifications',
      icon: LucideIcons.car,
      items: [
        _DetailItem(label: 'Type', value: vehicle.vehicleType.label),
        _DetailItem(label: 'Fuel', value: vehicle.fuelType.label),
        _DetailItem(
          label: 'Year',
          value: vehicle.manufacturingYear != null
              ? '${vehicle.manufacturingYear}'
              : '—',
        ),
        _DetailItem(
          label: 'Color',
          value: vehicle.color != null && vehicle.color!.isNotEmpty
              ? vehicle.color!
              : '—',
        ),
        _DetailItem(
          label: 'Seating Capacity',
          value: vehicle.seatingCapacity != null
              ? '${vehicle.seatingCapacity}'
              : '—',
        ),
      ],
    );

    final driverName = vehicle.driver?.name ?? vehicle.driverName;
    final driverPhone = vehicle.driver?.phone ?? vehicle.driverPhone;
    final hasDriver =
        vehicle.driver != null ||
        (driverName != null && driverName.trim().isNotEmpty);

    final driverCard = _DetailCard(
      title: 'Driver Summary',
      icon: LucideIcons.user,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (vehicle.driver != null)
            ShadButton.ghost(
              size: ShadButtonSize.sm,
              onPressed: () => context.go('/drivers/${vehicle.driver!.id}'),
              child: const Text('Profile'),
            ),
          ShadButton.outline(
            size: ShadButtonSize.sm,
            onPressed: () => _openAssignDriverDialog(context, vehicle),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  hasDriver ? LucideIcons.userCog : LucideIcons.userPlus,
                  size: 14,
                ),
                const SizedBox(width: 6),
                Text(hasDriver ? 'Change Driver' : 'Assign Driver'),
              ],
            ),
          ),
        ],
      ),
      items: [
        _DetailItem(
          label: 'Assigned Driver',
          value: driverName != null && driverName.isNotEmpty
              ? driverName
              : 'Unassigned',
        ),
        _DetailItem(
          label: 'Phone',
          value: driverPhone != null && driverPhone.isNotEmpty
              ? driverPhone
              : '—',
        ),
        if (vehicle.driver?.licenseNumber != null)
          _DetailItem(
            label: 'License Number',
            value: vehicle.driver!.licenseNumber!.toUpperCase(),
          ),
      ],
    );

    if (isDesktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 3, child: specsCard),
          const SizedBox(width: 16),
          Expanded(flex: 2, child: driverCard),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [specsCard, const SizedBox(height: 16), driverCard],
    );
  }
}

class _VehicleStatusSelector extends ConsumerStatefulWidget {
  final Vehicle vehicle;

  const _VehicleStatusSelector({required this.vehicle});

  @override
  ConsumerState<_VehicleStatusSelector> createState() =>
      _VehicleStatusSelectorState();
}

class _VehicleStatusSelectorState
    extends ConsumerState<_VehicleStatusSelector> {
  bool _isUpdating = false;

  Future<void> _updateStatus(VehicleStatus? nextStatus) async {
    if (_isUpdating ||
        nextStatus == null ||
        nextStatus == widget.vehicle.status) {
      return;
    }

    setState(() => _isUpdating = true);

    try {
      final updated = await ref
          .read(vehicleRepositoryProvider)
          .updateVehicleStatus(
            widget.vehicle.id,
            UpdateVehicleStatusRequest(status: nextStatus),
          );

      ref.invalidate(vehicleDetailProvider(widget.vehicle.id));
      ref.invalidate(vehicleListProvider);
      ref.invalidate(dashboardSummaryProvider);

      if (mounted) {
        ShadToaster.of(context).show(
          ShadToast(
            title: const Text('Status Updated'),
            description: Text(
              '${updated.vehicleNumber} is now ${updated.status.label}.',
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ShadToaster.of(context).show(
        ShadToast.destructive(
          title: const Text('Status Update Failed'),
          description: Text(e.message),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ShadToaster.of(context).show(
        const ShadToast.destructive(
          title: Text('Status Update Failed'),
          description: Text('An unexpected error occurred updating status.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 160,
      child: ShadSelect<VehicleStatus>(
        enabled: !_isUpdating,
        initialValue: widget.vehicle.status,
        selectedOptionBuilder: (context, value) => Text(
          'Status: ${value.label}',
          style: const TextStyle(fontSize: 12),
          overflow: TextOverflow.ellipsis,
        ),
        onChanged: _updateStatus,
        options: VehicleStatus.values
            .map(
              (status) => ShadOption<VehicleStatus>(
                value: status,
                child: Text(status.label, style: const TextStyle(fontSize: 12)),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget? trailing;
  final List<_DetailItem> items;

  const _DetailCard({
    required this.title,
    required this.icon,
    this.trailing,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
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
              Icon(icon, size: 16, color: colorScheme.foreground),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.foreground,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, thickness: 1, color: colorScheme.border),
          const SizedBox(height: 12),
          Wrap(
            spacing: 24,
            runSpacing: 10,
            children: items
                .map(
                  (item) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.label,
                        style: TextStyle(
                          fontSize: 11,
                          color: colorScheme.mutedForeground,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.value,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.foreground,
                        ),
                      ),
                    ],
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _DetailItem {
  final String label;
  final String value;

  const _DetailItem({required this.label, required this.value});
}
