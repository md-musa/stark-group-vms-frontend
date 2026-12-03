import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/features/drivers/models/driver.dart';
import 'package:frontend/features/drivers/models/driver_query_params.dart';
import 'package:frontend/features/drivers/models/driver_status.dart';
import 'package:frontend/features/drivers/providers/driver_providers.dart';
import 'package:frontend/features/drivers/widgets/delete_driver_dialog.dart';
import 'package:frontend/features/drivers/widgets/driver_filters_bar.dart';
import 'package:frontend/features/drivers/widgets/driver_form.dart';
import 'package:frontend/features/drivers/widgets/driver_table.dart';
import 'package:frontend/shared/widgets/app_pagination_bar.dart';
import 'package:frontend/shared/widgets/app_state_views.dart';

class DriversScreen extends ConsumerStatefulWidget {
  const DriversScreen({super.key});

  @override
  ConsumerState<DriversScreen> createState() => _DriversScreenState();
}

class _DriversScreenState extends ConsumerState<DriversScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    final initialSearch = ref.read(driverQueryParamsProvider).search;
    if (initialSearch != null && initialSearch.isNotEmpty) {
      _searchController.text = initialSearch;
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 350), () {
      final current = ref.read(driverQueryParamsProvider);
      ref.read(driverQueryParamsProvider.notifier).state = current.copyWith(
        search: () => value.trim().isEmpty ? null : value.trim(),
        page: 0,
      );
    });
  }

  void _onClearSearch() {
    _debounceTimer?.cancel();
    _searchController.clear();
    final current = ref.read(driverQueryParamsProvider);
    ref.read(driverQueryParamsProvider.notifier).state = current.copyWith(
      search: () => null,
      page: 0,
    );
  }

  void _onStatusChanged(DriverStatus? status) {
    final current = ref.read(driverQueryParamsProvider);
    ref.read(driverQueryParamsProvider.notifier).state = current.copyWith(
      status: () => status,
      page: 0,
    );
  }

  void _onResetAll() {
    _debounceTimer?.cancel();
    _searchController.clear();
    ref.read(driverQueryParamsProvider.notifier).state =
        const DriverQueryParams();
  }

  void _onPageChanged(int newPage) {
    final current = ref.read(driverQueryParamsProvider);
    ref.read(driverQueryParamsProvider.notifier).state = current.copyWith(
      page: newPage,
    );
  }

  void _onPageSizeChanged(int newSize) {
    final current = ref.read(driverQueryParamsProvider);
    ref.read(driverQueryParamsProvider.notifier).state = current.copyWith(
      size: newSize,
      page: 0,
    );
  }

  void _onSortChanged(String column, String direction) {
    final current = ref.read(driverQueryParamsProvider);
    ref.read(driverQueryParamsProvider.notifier).state = current.copyWith(
      sortBy: column,
      direction: direction,
      page: 0,
    );
  }

  void _navigateToAddDriver() {
    context.go('/drivers/new');
  }

  void _navigateToDriverDetail(Driver driver) {
    context.go('/drivers/${driver.id}');
  }

  void _handleEditDriver(Driver driver) {
    showShadDialog(
      context: context,
      builder: (dialogContext) {
        return ShadDialog(
          title: Text('Edit Driver (${driver.name})'),
          description: const Text(
            'Update driver contact, license, and status details.',
          ),
          constraints: const BoxConstraints(maxWidth: 680),
          child: DriverForm(
            initialDriver: driver,
            isDialog: true,
            onCancel: () => Navigator.of(dialogContext).pop(),
            onSuccess: (_) => Navigator.of(dialogContext).pop(),
          ),
        );
      },
    );
  }

  Future<void> _handleDeleteDriver(
    Driver driver,
    int currentPageItemsCount,
  ) async {
    final deleted = await showShadDialog<bool>(
      context: context,
      builder: (dialogContext) => DeleteDriverDialog(driver: driver),
    );

    if (deleted == true && mounted) {
      final params = ref.read(driverQueryParamsProvider);
      if (currentPageItemsCount == 1 && params.page > 0) {
        ref.read(driverQueryParamsProvider.notifier).state = params.copyWith(
          page: params.page - 1,
        );
      } else {
        ref.invalidate(driverListProvider);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final breakpoint = context.breakpoint;
    final isDesktop = breakpoint >= ShadBreakpointLG(1024);

    final params = ref.watch(driverQueryParamsProvider);
    final driverListAsync = ref.watch(driverListProvider);

    return SingleChildScrollView(
      padding: EdgeInsets.all(isDesktop ? 28 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(context, isDesktop),
          const SizedBox(height: 20),
          DriverFiltersBar(
            searchController: _searchController,
            onSearchChanged: _onSearchChanged,
            onClearSearch: _onClearSearch,
            selectedStatus: params.status,
            onStatusChanged: _onStatusChanged,
            onResetAll: _onResetAll,
            hasActiveFilters: params.hasActiveFilters,
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: colorScheme.card,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: colorScheme.border),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: driverListAsync.when(
                loading: () =>
                    const AppLoadingState(message: 'Loading drivers...'),
                error: (error, _) => AppErrorState(
                  title: 'Failed to load drivers',
                  message: error.toString(),
                  defaultMessage: 'An unexpected error occurred while fetching driver data.',
                  onRetry: () => ref.invalidate(driverListProvider),
                ),
                data: (pageResponse) {
                  if (pageResponse.totalElements == 0) {
                    if (params.hasActiveFilters) {
                      return AppNoResultsState(
                        title: 'No drivers found',
                        description: 'No drivers match your current search query or filter criteria.',
                        onReset: _onResetAll,
                      );
                    }
                    return AppEmptyState(
                      icon: LucideIcons.users,
                      title: 'No drivers registered',
                      description: 'Get started by adding your first driver to the Fleetora system.',
                      actionLabel: 'Add Driver',
                      onAction: _navigateToAddDriver,
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DriverTable(
                        drivers: pageResponse.content,
                        sortBy: params.sortBy,
                        sortDirection: params.direction,
                        onSort: _onSortChanged,
                        onViewTap: _navigateToDriverDetail,
                        onEditTap: _handleEditDriver,
                        onDeleteTap: (d) =>
                            _handleDeleteDriver(d, pageResponse.content.length),
                      ),
                      AppPaginationBar(
                        currentPage: pageResponse.page,
                        totalPages: pageResponse.totalPages,
                        totalItems: pageResponse.totalElements,
                        pageSize: pageResponse.size,
                        itemLabel: 'drivers',
                        onPageChanged: _onPageChanged,
                        onPageSizeChanged: _onPageSizeChanged,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isDesktop) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Drivers',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: colorScheme.foreground,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Manage drivers, licenses, contact records, and availability.',
          style: TextStyle(fontSize: 14, color: colorScheme.mutedForeground),
        ),
      ],
    );

    final actionBlock = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ShadButton.outline(
          size: ShadButtonSize.sm,
          onPressed: () => ref.invalidate(driverListProvider),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.refreshCw, size: 14),
              SizedBox(width: 6),
              Text('Refresh'),
            ],
          ),
        ),
        const SizedBox(width: 10),
        ShadButton(
          size: ShadButtonSize.sm,
          onPressed: _navigateToAddDriver,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.plus, size: 16),
              SizedBox(width: 6),
              Text('Add Driver'),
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
