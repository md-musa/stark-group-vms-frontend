import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/features/drivers/models/driver.dart';
import 'package:frontend/features/drivers/providers/driver_providers.dart';
import 'package:frontend/features/drivers/widgets/driver_form.dart';
import 'package:frontend/shared/widgets/app_state_views.dart';

class EditDriverScreen extends ConsumerWidget {
  final int? driverId;
  final Driver? driver;

  const EditDriverScreen({super.key, this.driverId, this.driver});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (driver != null) {
      return _EditDriverContent(driver: driver!);
    }

    if (driverId == null) {
      return _DriverNotFoundView(onBack: () => context.go('/drivers'));
    }

    final driverAsync = ref.watch(driverDetailProvider(driverId!));
    return driverAsync.when(
      loading: () => const AppLoadingState(message: 'Loading driver...'),
      error: (error, _) => AppErrorState(
        title: 'Failed to load driver',
        message: error.toString(),
        onRetry: () => ref.invalidate(driverDetailProvider(driverId!)),
      ),
      data: (loadedDriver) => _EditDriverContent(driver: loadedDriver),
    );
  }
}

class _EditDriverContent extends StatelessWidget {
  final Driver driver;

  const _EditDriverContent({required this.driver});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final breakpoint = context.breakpoint;
    final isMobile = breakpoint < ShadBreakpointMD(768);

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildBreadcrumb(context),
              const SizedBox(height: 12),
              _buildHeader(context),
              const SizedBox(height: 24),
              Container(
                padding: EdgeInsets.all(isMobile ? 16 : 24),
                decoration: BoxDecoration(
                  color: colorScheme.card,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: colorScheme.border),
                ),
                child: DriverForm(
                  initialDriver: driver,
                  onCancel: () => context.go('/drivers/${driver.id}'),
                  onSuccess: (_) => context.go('/drivers/${driver.id}'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBreadcrumb(BuildContext context) {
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
        Text(
          'Edit Driver',
          style: TextStyle(
            fontSize: 13,
            color: colorScheme.foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Edit Driver',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: colorScheme.foreground,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Update profile and license details for ${driver.name}.',
          style: TextStyle(fontSize: 14, color: colorScheme.mutedForeground),
        ),
      ],
    );
  }
}

class _DriverNotFoundView extends StatelessWidget {
  final VoidCallback onBack;

  const _DriverNotFoundView({required this.onBack});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              LucideIcons.triangleAlert,
              size: 40,
              color: Color(0xFFDC2626),
            ),
            const SizedBox(height: 12),
            Text(
              'Driver Not Found',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: colorScheme.foreground,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Please select a driver from the list to edit their details.',
              style: TextStyle(
                fontSize: 14,
                color: colorScheme.mutedForeground,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ShadButton(
              onPressed: onBack,
              child: const Text('Back to Drivers'),
            ),
          ],
        ),
      ),
    );
  }
}
