import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/features/vehicles/models/vehicle.dart';
import 'package:frontend/features/vehicles/models/vehicle_enums.dart';
import 'package:frontend/features/vehicles/widgets/vehicle_status_badge.dart';

class VehicleTable extends StatelessWidget {
  final List<Vehicle> vehicles;
  final ValueChanged<Vehicle>? onActionTap;
  final ValueChanged<Vehicle>? onEditTap;
  final ValueChanged<Vehicle>? onDeleteTap;
  final String sortBy;
  final String sortDirection;
  final void Function(String column, String direction)? onSort;

  const VehicleTable({
    super.key,
    required this.vehicles,
    this.onActionTap,
    this.onEditTap,
    this.onDeleteTap,
    this.sortBy = 'createdAt',
    this.sortDirection = 'DESC',
    this.onSort,
  });

  void _handleSort(String column) {
    if (onSort == null) return;
    if (sortBy == column) {
      final nextDirection = sortDirection == 'ASC' ? 'DESC' : 'ASC';
      onSort!(column, nextDirection);
    } else {
      onSort!(column, 'ASC');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 680) {
          return Column(
            children: vehicles
                .map(
                  (vehicle) => _VehicleMobileCard(
                    vehicle: vehicle,
                    onView: onActionTap,
                    onEdit: onEditTap,
                    onDelete: onDeleteTap,
                  ),
                )
                .toList(growable: false),
          );
        }

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: DataTable(
              showCheckboxColumn: false,
              headingRowColor: WidgetStateProperty.all(
                colorScheme.muted.withAlpha(80),
              ),
              dividerThickness: 1,
              horizontalMargin: 20,
              columnSpacing: 24,
              dataRowMinHeight: 56,
              dataRowMaxHeight: 56,
              headingRowHeight: 44,
              columns: [
                _buildHeaderColumn(
                  'Vehicle Number',
                  context,
                  sortField: 'vehicleNumber',
                ),
                _buildHeaderColumn('Type', context, sortField: 'vehicleType'),
                _buildHeaderColumn(
                  'Brand / Model',
                  context,
                  sortField: 'brand',
                ),
                _buildHeaderColumn(
                  'Year',
                  context,
                  sortField: 'manufacturingYear',
                ),
                _buildHeaderColumn('Driver', context, sortField: 'driverName'),
                _buildHeaderColumn('Fuel', context, sortField: 'fuelType'),
                _buildHeaderColumn('Status', context, sortField: 'status'),
                _buildHeaderColumn('Actions', context, isCenter: true),
              ],
              rows: vehicles.map((v) => _buildDataRow(v, context)).toList(),
            ),
          ),
        );
      },
    );
  }

  DataColumn _buildHeaderColumn(
    String label,
    BuildContext context, {
    String? sortField,
    bool isCenter = false,
  }) {
    final colorScheme = ShadTheme.of(context).colorScheme;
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
              sortDirection == 'ASC'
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

  DataRow _buildDataRow(Vehicle vehicle, BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    return DataRow(
      onSelectChanged: onActionTap == null
          ? null
          : (_) => onActionTap!(vehicle),
      mouseCursor: WidgetStateProperty.all(
        onActionTap == null
            ? SystemMouseCursors.basic
            : SystemMouseCursors.click,
      ),
      color: WidgetStateProperty.resolveWith((states) {
        if (onActionTap != null && states.contains(WidgetState.hovered)) {
          return colorScheme.accent.withAlpha(100);
        }
        return null;
      }),
      cells: [
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: colorScheme.secondary,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  _iconForType(vehicle.vehicleType),
                  size: 15,
                  color: colorScheme.foreground,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                vehicle.vehicleNumber,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.foreground,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        ),
        DataCell(
          Text(
            vehicle.vehicleType.label,
            style: TextStyle(
              fontSize: 13,
              color: colorScheme.foreground,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        DataCell(
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                vehicle.brand,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.foreground,
                ),
              ),
              Text(
                vehicle.model,
                style: TextStyle(
                  fontSize: 11,
                  color: colorScheme.mutedForeground,
                ),
              ),
            ],
          ),
        ),
        DataCell(
          Text(
            vehicle.manufacturingYear != null
                ? '${vehicle.manufacturingYear}'
                : '—',
            style: TextStyle(fontSize: 13, color: colorScheme.foreground),
          ),
        ),
        DataCell(
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                vehicle.driverName != null && vehicle.driverName!.isNotEmpty
                    ? vehicle.driverName!
                    : 'Unassigned',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color:
                      vehicle.driverName != null &&
                          vehicle.driverName!.isNotEmpty
                      ? colorScheme.foreground
                      : colorScheme.mutedForeground,
                ),
              ),
              if (vehicle.driverPhone != null &&
                  vehicle.driverPhone!.isNotEmpty)
                Text(
                  vehicle.driverPhone!,
                  style: TextStyle(
                    fontSize: 11,
                    color: colorScheme.mutedForeground,
                  ),
                ),
            ],
          ),
        ),
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: colorScheme.secondary,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              vehicle.fuelType.label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: colorScheme.foreground,
              ),
            ),
          ),
        ),
        DataCell(VehicleStatusBadge(status: vehicle.status)),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ShadTooltip(
                builder: (_) => const Text('Edit vehicle'),
                child: ShadButton.ghost(
                  size: ShadButtonSize.sm,
                  onPressed: () => onEditTap?.call(vehicle),
                  child: const Icon(LucideIcons.pencil, size: 16),
                ),
              ),
              ShadTooltip(
                builder: (_) => const Text('Delete vehicle'),
                child: ShadButton.ghost(
                  size: ShadButtonSize.sm,
                  onPressed: () => onDeleteTap?.call(vehicle),
                  child: const Icon(
                    LucideIcons.trash2,
                    size: 16,
                    color: Color(0xFFDC2626),
                  ),
                ),
              ),
              ShadTooltip(
                builder: (_) => const Text('View vehicle details'),
                child: ShadButton.ghost(
                  size: ShadButtonSize.sm,
                  onPressed: () => onActionTap?.call(vehicle),
                  child: const Icon(LucideIcons.eye, size: 16),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  IconData _iconForType(VehicleType type) {
    return switch (type) {
      VehicleType.car => LucideIcons.car,
      VehicleType.suv => LucideIcons.carFront,
      VehicleType.van => LucideIcons.bus,
      VehicleType.microbus => LucideIcons.bus,
      VehicleType.bus => LucideIcons.bus,
      VehicleType.truck => LucideIcons.truck,
      VehicleType.pickup => LucideIcons.truck,
      VehicleType.motorcycle => LucideIcons.bike,
    };
  }
}

class _VehicleMobileCard extends StatelessWidget {
  final Vehicle vehicle;
  final ValueChanged<Vehicle>? onView;
  final ValueChanged<Vehicle>? onEdit;
  final ValueChanged<Vehicle>? onDelete;

  const _VehicleMobileCard({
    required this.vehicle,
    this.onView,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      decoration: BoxDecoration(
        color: colorScheme.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colorScheme.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onView == null ? null : () => onView!(vehicle),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        vehicle.vehicleNumber,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'monospace',
                          color: colorScheme.foreground,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    VehicleStatusBadge(status: vehicle.status),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  '${vehicle.brandModel} · ${vehicle.vehicleType.label}',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.mutedForeground,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _VehicleDetailChip(
                      label: 'Driver',
                      value: vehicle.driverName ?? 'Unassigned',
                    ),
                    _VehicleDetailChip(
                      label: 'Fuel',
                      value: vehicle.fuelType.label,
                    ),
                    if (vehicle.manufacturingYear != null)
                      _VehicleDetailChip(
                        label: 'Year',
                        value: '${vehicle.manufacturingYear}',
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                const Divider(height: 1),
                Align(
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _VehicleActionButton(
                        label: 'View details',
                        icon: LucideIcons.eye,
                        onPressed: onView == null
                            ? null
                            : () => onView!(vehicle),
                      ),
                      _VehicleActionButton(
                        label: 'Edit vehicle',
                        icon: LucideIcons.pencil,
                        onPressed: onEdit == null
                            ? null
                            : () => onEdit!(vehicle),
                      ),
                      _VehicleActionButton(
                        label: 'Delete vehicle',
                        icon: LucideIcons.trash2,
                        color: colorScheme.destructive,
                        onPressed: onDelete == null
                            ? null
                            : () => onDelete!(vehicle),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VehicleDetailChip extends StatelessWidget {
  final String label;
  final String value;

  const _VehicleDetailChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(maxWidth: 220),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: colorScheme.secondary,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '$label · $value',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 11, color: colorScheme.foreground),
      ),
    );
  }
}

class _VehicleActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color? color;
  final VoidCallback? onPressed;

  const _VehicleActionButton({
    required this.label,
    required this.icon,
    this.color,
    this.onPressed,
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
