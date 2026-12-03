import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/features/drivers/models/driver.dart';
import 'package:frontend/features/drivers/widgets/driver_status_badge.dart';

class DriverTable extends StatelessWidget {
  final List<Driver> drivers;
  final ValueChanged<Driver>? onViewTap;
  final ValueChanged<Driver>? onEditTap;
  final ValueChanged<Driver>? onDeleteTap;
  final String sortBy;
  final String sortDirection;
  final void Function(String column, String direction)? onSort;

  const DriverTable({
    super.key,
    required this.drivers,
    this.onViewTap,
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
              dataRowMinHeight: 56,
              dataRowMaxHeight: 56,
              headingRowHeight: 44,
              columns: [
                _buildHeaderColumn('Name', context, sortField: 'name'),
                _buildHeaderColumn('Phone', context, sortField: 'phone'),
                _buildHeaderColumn('Email', context, sortField: 'email'),
                _buildHeaderColumn(
                  'License No.',
                  context,
                  sortField: 'licenseNumber',
                ),
                _buildHeaderColumn(
                  'License Expiry',
                  context,
                  sortField: 'licenseExpiryDate',
                ),
                _buildHeaderColumn('Status', context, sortField: 'status'),
                _buildHeaderColumn('Actions', context),
              ],
              rows: drivers.map((d) => _buildDataRow(d, context)).toList(),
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

  DataRow _buildDataRow(Driver driver, BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final dateFormat = DateFormat('MMM d, yyyy');

    return DataRow(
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
                  LucideIcons.user,
                  size: 15,
                  color: colorScheme.foreground,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                driver.name,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.foreground,
                ),
              ),
            ],
          ),
        ),
        DataCell(
          Text(
            driver.phone,
            style: TextStyle(
              fontSize: 13,
              color: colorScheme.foreground,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        DataCell(
          Text(
            driver.email != null && driver.email!.isNotEmpty
                ? driver.email!
                : '—',
            style: TextStyle(
              fontSize: 13,
              color: driver.email != null && driver.email!.isNotEmpty
                  ? colorScheme.foreground
                  : colorScheme.mutedForeground,
            ),
          ),
        ),
        DataCell(
          Text(
            driver.licenseNumber.toUpperCase(),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colorScheme.foreground,
              fontFamily: 'monospace',
            ),
          ),
        ),
        DataCell(
          _buildExpiryCell(driver.licenseExpiryDate, dateFormat, colorScheme),
        ),
        DataCell(DriverStatusBadge(status: driver.status)),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ShadTooltip(
                builder: (_) => const Text('View driver details'),
                child: ShadButton.ghost(
                  size: ShadButtonSize.sm,
                  onPressed: () => onViewTap?.call(driver),
                  child: const Icon(LucideIcons.eye, size: 16),
                ),
              ),
              ShadTooltip(
                builder: (_) => const Text('Edit driver'),
                child: ShadButton.ghost(
                  size: ShadButtonSize.sm,
                  onPressed: () => onEditTap?.call(driver),
                  child: const Icon(LucideIcons.pencil, size: 16),
                ),
              ),
              ShadTooltip(
                builder: (_) => const Text('Delete driver'),
                child: ShadButton.ghost(
                  size: ShadButtonSize.sm,
                  onPressed: () => onDeleteTap?.call(driver),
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
  }

  Widget _buildExpiryCell(
    DateTime? expiryDate,
    DateFormat dateFormat,
    ShadColorScheme colorScheme,
  ) {
    if (expiryDate == null) {
      return Text(
        '—',
        style: TextStyle(fontSize: 13, color: colorScheme.mutedForeground),
      );
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expiry = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
    final isExpired = expiry.isBefore(today);
    final isExpiringSoon =
        !isExpired && !expiry.isAfter(today.add(const Duration(days: 30)));

    final textColor = isExpired
        ? const Color(0xFFDC2626)
        : isExpiringSoon
        ? const Color(0xFF92400E)
        : colorScheme.foreground;

    return Text(
      dateFormat.format(expiryDate),
      style: TextStyle(
        fontSize: 13,
        fontWeight: (isExpired || isExpiringSoon)
            ? FontWeight.w600
            : FontWeight.w400,
        color: textColor,
      ),
    );
  }
}
