import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/shared/widgets/app_state_views.dart';

class VehicleLoadingState extends StatelessWidget {
  const VehicleLoadingState({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppLoadingState(message: 'Loading vehicles...');
  }
}

class VehicleEmptyState extends StatelessWidget {
  final VoidCallback onAddVehicle;

  const VehicleEmptyState({super.key, required this.onAddVehicle});

  @override
  Widget build(BuildContext context) {
    return AppEmptyState(
      icon: LucideIcons.car,
      title: 'No vehicles in fleet',
      description:
          'Get started by adding your first vehicle to the Fleetora fleet.',
      actionLabel: 'Add Vehicle',
      onAction: onAddVehicle,
    );
  }
}

class VehicleNoResultsState extends StatelessWidget {
  final VoidCallback onResetFilters;

  const VehicleNoResultsState({super.key, required this.onResetFilters});

  @override
  Widget build(BuildContext context) {
    return AppNoResultsState(
      title: 'No vehicles found',
      description:
          'No vehicles match your current search query or filter criteria.',
      actionLabel: 'Reset Filters',
      onReset: onResetFilters,
    );
  }
}

class VehicleErrorState extends StatelessWidget {
  final String? message;
  final VoidCallback onRetry;

  const VehicleErrorState({super.key, this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return AppErrorState(
      title: 'Failed to load vehicles',
      message: message,
      defaultMessage: 'An unexpected error occurred while fetching fleet data.',
      onRetry: onRetry,
    );
  }
}
