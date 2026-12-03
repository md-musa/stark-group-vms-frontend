import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/core/network/api_exception.dart';
import 'package:frontend/features/dashboard/providers/dashboard_providers.dart';
import 'package:frontend/features/drivers/models/driver.dart';
import 'package:frontend/features/drivers/providers/driver_providers.dart';
import 'package:frontend/features/vehicles/models/assign_driver_request.dart';
import 'package:frontend/features/vehicles/models/vehicle.dart';
import 'package:frontend/features/vehicles/providers/vehicle_providers.dart';
import 'package:frontend/features/vehicles/repositories/vehicle_repository.dart';
import 'package:frontend/shared/widgets/app_state_views.dart';

class AssignDriverDialog extends ConsumerStatefulWidget {
  final Vehicle vehicle;

  const AssignDriverDialog({super.key, required this.vehicle});

  @override
  ConsumerState<AssignDriverDialog> createState() => _AssignDriverDialogState();
}

class _AssignDriverDialogState extends ConsumerState<AssignDriverDialog> {
  int? _selectedDriverId;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedDriverId = widget.vehicle.driver?.id;
  }

  Future<void> _handleAssign() async {
    if (_isSubmitting || _selectedDriverId == null) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final updated = await ref
          .read(vehicleRepositoryProvider)
          .assignDriver(
            widget.vehicle.id,
            AssignDriverRequest(driverId: _selectedDriverId!),
          );

      ref.invalidate(vehicleDetailProvider(widget.vehicle.id));
      ref.invalidate(vehicleListProvider);
      ref.invalidate(dashboardSummaryProvider);

      if (mounted) {
        Navigator.of(context).pop(updated);
        ShadToaster.of(context).show(
          ShadToast(
            title: const Text('Driver Assigned'),
            description: Text(
              '${updated.driver?.name ?? updated.driverName ?? 'Driver'} assigned to ${updated.vehicleNumber}.',
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = 'Failed to assign driver. Please try again.';
      });
    }
  }

  Future<void> _handleUnassign() async {
    if (_isSubmitting) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final updated = await ref
          .read(vehicleRepositoryProvider)
          .unassignDriver(widget.vehicle.id);

      ref.invalidate(vehicleDetailProvider(widget.vehicle.id));
      ref.invalidate(vehicleListProvider);
      ref.invalidate(dashboardSummaryProvider);

      if (mounted) {
        Navigator.of(context).pop(updated);
        ShadToaster.of(context).show(
          ShadToast(
            title: const Text('Driver Unassigned'),
            description: Text('Driver removed from ${updated.vehicleNumber}.'),
          ),
        );
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = 'Failed to unassign driver. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final driversAsync = ref.watch(activeDriversProvider);
    final hasAssignedDriver =
        widget.vehicle.driver != null ||
        (widget.vehicle.driverName != null &&
            widget.vehicle.driverName!.trim().isNotEmpty);

    return ShadDialog(
      constraints: const BoxConstraints(maxWidth: 500),
      title: Text('Assign Driver (${widget.vehicle.vehicleNumber})'),
      description: const Text(
        'Select an active driver to assign to this vehicle, or unassign the current driver.',
      ),
      actions: [
        if (hasAssignedDriver)
          ShadButton.destructive(
            size: ShadButtonSize.sm,
            enabled: !_isSubmitting,
            onPressed: _handleUnassign,
            child: const Text('Unassign'),
          ),
        ShadButton.outline(
          size: ShadButtonSize.sm,
          enabled: !_isSubmitting,
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ShadButton(
          size: ShadButtonSize.sm,
          enabled: !_isSubmitting && _selectedDriverId != null,
          onPressed: _handleAssign,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_isSubmitting) ...[
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 8),
                const Text('Saving...'),
              ] else ...[
                const Icon(LucideIcons.userCheck, size: 15),
                const SizedBox(width: 6),
                const Text('Assign'),
              ],
            ],
          ),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFFCA5A5)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      LucideIcons.triangleAlert,
                      size: 14,
                      color: Color(0xFFDC2626),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFFB91C1C),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            driversAsync.when(
              loading: () =>
                  const AppLoadingState(message: 'Loading active drivers...'),
              error: (error, _) => AppErrorState(
                title: 'Failed to load active drivers',
                message: error.toString(),
                onRetry: () => ref.invalidate(activeDriversProvider),
              ),
              data: (drivers) => _buildDriverSelector(context, drivers),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDriverSelector(BuildContext context, List<Driver> drivers) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    if (drivers.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colorScheme.muted.withAlpha(60),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: colorScheme.border),
        ),
        child: Text(
          'No active drivers available. Add or activate a driver first.',
          style: TextStyle(fontSize: 13, color: colorScheme.mutedForeground),
        ),
      );
    }

    final validSelection = drivers.any((d) => d.id == _selectedDriverId)
        ? _selectedDriverId
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Active Driver',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: colorScheme.foreground,
          ),
        ),
        const SizedBox(height: 6),
        ShadSelect<int>(
          initialValue: validSelection,
          placeholder: const Text('Select an active driver'),
          selectedOptionBuilder: (context, value) {
            final match = drivers.where((d) => d.id == value).firstOrNull;
            return Text(
              match != null
                  ? '${match.name} (${match.phone})'
                  : 'Select an active driver',
              overflow: TextOverflow.ellipsis,
            );
          },
          onChanged: (value) => setState(() {
            _selectedDriverId = value;
            _errorMessage = null;
          }),
          options: drivers
              .map(
                (driver) => ShadOption<int>(
                  value: driver.id,
                  child: Text(
                    '${driver.name} • ${driver.phone} (${driver.licenseNumber.toUpperCase()})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}
