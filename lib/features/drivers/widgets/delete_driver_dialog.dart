import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/core/network/api_exception.dart';
import 'package:frontend/features/dashboard/providers/dashboard_providers.dart';
import 'package:frontend/features/drivers/models/driver.dart';
import 'package:frontend/features/drivers/providers/driver_providers.dart';
import 'package:frontend/features/drivers/repositories/driver_repository.dart';

class DeleteDriverDialog extends ConsumerStatefulWidget {
  final Driver driver;
  final VoidCallback? onDeleted;

  const DeleteDriverDialog({
    super.key,
    required this.driver,
    this.onDeleted,
  });

  @override
  ConsumerState<DeleteDriverDialog> createState() => _DeleteDriverDialogState();
}

class _DeleteDriverDialogState extends ConsumerState<DeleteDriverDialog> {
  bool _isDeleting = false;
  String? _errorMessage;
  bool _isConflictError = false;

  Future<void> _handleDelete() async {
    if (_isDeleting) return;

    setState(() {
      _isDeleting = true;
      _errorMessage = null;
      _isConflictError = false;
    });

    try {
      final repository = ref.read(driverRepositoryProvider);
      await repository.deleteDriver(widget.driver.id);

      ref.invalidate(driverDetailProvider(widget.driver.id));
      ref.invalidate(dashboardSummaryProvider);

      if (mounted) {
        Navigator.of(context).pop(true);
        ShadToaster.of(context).show(
          ShadToast(
            title: const Text('Driver Deleted'),
            description: Text(
              'Driver "${widget.driver.name}" has been successfully deleted.',
            ),
          ),
        );
        widget.onDeleted?.call();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isDeleting = false;
        _isConflictError = e.statusCode == 409;
        _errorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isDeleting = false;
        _isConflictError = false;
        _errorMessage =
            'An unexpected error occurred while deleting the driver. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    return ShadDialog.alert(
      constraints: const BoxConstraints(maxWidth: 480),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(
              LucideIcons.triangleAlert,
              size: 18,
              color: Color(0xFFDC2626),
            ),
          ),
          const SizedBox(width: 10),
          const Text('Delete Driver'),
        ],
      ),
      description: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text.rich(
              TextSpan(
                style: TextStyle(
                  fontSize: 14,
                  color: colorScheme.mutedForeground,
                  height: 1.5,
                ),
                children: [
                  const TextSpan(
                    text: 'Are you sure you want to permanently delete driver ',
                  ),
                  TextSpan(
                    text: widget.driver.name,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.foreground,
                    ),
                  ),
                  TextSpan(
                    text: ' (${widget.driver.licenseNumber.toUpperCase()})?',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: colorScheme.muted.withAlpha(80),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: colorScheme.border),
              ),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.info,
                    size: 14,
                    color: colorScheme.mutedForeground,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Drivers currently assigned to a vehicle cannot be deleted until unassigned.',
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.mutedForeground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: _isConflictError
                      ? const Color(0xFFFFFBEB)
                      : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: _isConflictError
                        ? const Color(0xFFFCD34D)
                        : const Color(0xFFFCA5A5),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      LucideIcons.circleAlert,
                      size: 15,
                      color: _isConflictError
                          ? const Color(0xFFB45309)
                          : const Color(0xFFDC2626),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_isConflictError)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 2),
                              child: Text(
                                'Driver Assigned to Vehicle',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF92400E),
                                ),
                              ),
                            ),
                          Text(
                            _errorMessage!,
                            style: TextStyle(
                              fontSize: 12,
                              color: _isConflictError
                                  ? const Color(0xFF92400E)
                                  : const Color(0xFFB91C1C),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        ShadButton.outline(
          enabled: !_isDeleting,
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ShadButton.destructive(
          enabled: !_isDeleting,
          onPressed: _handleDelete,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_isDeleting) ...[
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 8),
                const Text('Deleting...'),
              ] else ...[
                const Icon(LucideIcons.trash2, size: 16),
                const SizedBox(width: 6),
                const Text('Delete'),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
