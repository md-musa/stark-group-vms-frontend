import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/core/network/api_exception.dart';
import 'package:frontend/features/dashboard/providers/dashboard_providers.dart';
import 'package:frontend/features/maintenance/models/maintenance_record.dart';
import 'package:frontend/features/maintenance/providers/maintenance_providers.dart';
import 'package:frontend/features/maintenance/repositories/maintenance_repository.dart';

class DeleteMaintenanceDialog extends ConsumerStatefulWidget {
  final MaintenanceRecord record;
  final VoidCallback? onDeleted;

  const DeleteMaintenanceDialog({
    super.key,
    required this.record,
    this.onDeleted,
  });

  @override
  ConsumerState<DeleteMaintenanceDialog> createState() =>
      _DeleteMaintenanceDialogState();
}

class _DeleteMaintenanceDialogState
    extends ConsumerState<DeleteMaintenanceDialog> {
  bool _isDeleting = false;
  String? _errorMessage;

  Future<void> _handleDelete() async {
    if (_isDeleting) return;

    setState(() {
      _isDeleting = true;
      _errorMessage = null;
    });

    try {
      await ref
          .read(maintenanceRepositoryProvider)
          .deleteMaintenanceRecord(widget.record.id);

      ref.invalidate(
        vehicleMaintenanceHistoryProvider(widget.record.vehicleId),
      );
      ref.invalidate(dashboardSummaryProvider);
      ref.invalidate(maintenanceSummaryProvider);

      if (mounted) {
        Navigator.of(context).pop(true);
        ShadToaster.of(context).show(
          ShadToast(
            title: const Text('Maintenance Record Deleted'),
            description: Text(
              '"${widget.record.maintenanceType}" (${widget.record.formattedCost}) has been removed.',
            ),
          ),
        );
        widget.onDeleted?.call();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isDeleting = false;
        _errorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isDeleting = false;
        _errorMessage = 'An unexpected error occurred while deleting the maintenance record.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final dateText = widget.record.maintenanceDate != null
        ? ' on ${DateFormat('MMM d, yyyy').format(widget.record.maintenanceDate!)}'
        : '';

    return ShadDialog.alert(
      constraints: const BoxConstraints(maxWidth: 460),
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
          const Flexible(child: Text('Delete Maintenance Record')),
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
                    text: 'Are you sure you want to permanently delete ',
                  ),
                  TextSpan(
                    text: widget.record.maintenanceType,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.foreground,
                    ),
                  ),
                  TextSpan(text: ' (${widget.record.formattedCost}$dateText)?'),
                ],
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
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
                      LucideIcons.circleAlert,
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
