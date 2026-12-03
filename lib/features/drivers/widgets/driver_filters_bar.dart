import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/features/drivers/models/driver_status.dart';

class DriverFiltersBar extends StatelessWidget {
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final DriverStatus? selectedStatus;
  final ValueChanged<DriverStatus?> onStatusChanged;
  final VoidCallback onResetAll;
  final bool hasActiveFilters;

  const DriverFiltersBar({
    super.key,
    required this.searchController,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.selectedStatus,
    required this.onStatusChanged,
    required this.onResetAll,
    required this.hasActiveFilters,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final breakpoint = context.breakpoint;
    final isDesktop = breakpoint >= ShadBreakpointLG(1024);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colorScheme.border),
      ),
      child: isDesktop ? _buildDesktopLayout() : _buildMobileLayout(),
    );
  }

  Widget _buildDesktopLayout() {
    return Row(
      children: [
        Expanded(flex: 3, child: _buildSearchField()),
        const SizedBox(width: 12),
        Expanded(flex: 2, child: _buildStatusFilter()),
        if (hasActiveFilters) ...[
          const SizedBox(width: 12),
          ShadButton.outline(
            size: ShadButtonSize.sm,
            onPressed: onResetAll,
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.rotateCcw, size: 14),
                SizedBox(width: 6),
                Text('Reset'),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMobileLayout() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSearchField(),
        const SizedBox(height: 12),
        _buildStatusFilter(),
        if (hasActiveFilters) ...[
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: ShadButton.outline(
              size: ShadButtonSize.sm,
              onPressed: onResetAll,
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.rotateCcw, size: 14),
                  SizedBox(width: 6),
                  Text('Reset Filters'),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSearchField() {
    return ShadInput(
      controller: searchController,
      onChanged: onSearchChanged,
      placeholder: const Text('Search by name, phone, email, license...'),
      leading: const Padding(
        padding: EdgeInsets.only(left: 8, right: 4),
        child: Icon(LucideIcons.search, size: 16, color: Color(0xFF71717A)),
      ),
      trailing: searchController.text.isNotEmpty
          ? GestureDetector(
              onTap: onClearSearch,
              child: const Padding(
                padding: EdgeInsets.only(right: 8),
                child: Icon(LucideIcons.x, size: 14, color: Color(0xFF71717A)),
              ),
            )
          : null,
    );
  }

  Widget _buildStatusFilter() {
    return ShadSelect<DriverStatus?>(
      initialValue: selectedStatus,
      placeholder: const Text('All Statuses'),
      selectedOptionBuilder: (context, value) =>
          Text(value == null ? 'All Statuses' : 'Status: ${value.label}'),
      onChanged: onStatusChanged,
      options: [
        const ShadOption<DriverStatus?>(
          value: null,
          child: Text('All Statuses'),
        ),
        ...DriverStatus.values.map(
          (status) => ShadOption<DriverStatus?>(
            value: status,
            child: Text(status.label),
          ),
        ),
      ],
    );
  }
}
