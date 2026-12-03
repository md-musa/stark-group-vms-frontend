import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/features/maintenance/models/maintenance_record.dart';
import 'package:frontend/features/maintenance/providers/maintenance_providers.dart';
import 'package:frontend/shared/widgets/app_state_views.dart';

class MaintenanceDetailDialog extends ConsumerWidget {
  final int recordId;
  final void Function(MaintenanceRecord record)? onEdit;
  final void Function(MaintenanceRecord record)? onDelete;

  const MaintenanceDetailDialog({
    super.key,
    required this.recordId,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recordAsync = ref.watch(maintenanceDetailProvider(recordId));
    final record = recordAsync.valueOrNull;

    return ShadDialog(
      constraints: const BoxConstraints(maxWidth: 560),
      title: const Text('Maintenance Record Details'),
      actions: [
        if (record != null && onDelete != null)
          ShadButton.destructive(
            size: ShadButtonSize.sm,
            onPressed: () {
              Navigator.of(context).pop();
              onDelete!(record);
            },
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.trash2, size: 14),
                SizedBox(width: 6),
                Text('Delete'),
              ],
            ),
          ),
        if (record != null && onEdit != null)
          ShadButton.outline(
            size: ShadButtonSize.sm,
            onPressed: () {
              Navigator.of(context).pop();
              onEdit!(record);
            },
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.pencil, size: 14),
                SizedBox(width: 6),
                Text('Edit'),
              ],
            ),
          ),
        ShadButton.outline(
          size: ShadButtonSize.sm,
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
      child: recordAsync.when(
        loading: () =>
            const AppLoadingState(message: 'Loading maintenance record...'),
        error: (error, _) => AppErrorState(
          title: 'Failed to load maintenance record',
          message: error.toString(),
          onRetry: () => ref.invalidate(maintenanceDetailProvider(recordId)),
        ),
        data: (data) => _DetailBody(record: data),
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  final MaintenanceRecord record;

  const _DetailBody({required this.record});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final dateFormat = DateFormat('MMM d, yyyy');
    final dateTimeFormat = DateFormat('MMM d, yyyy • h:mm a');

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colorScheme.muted.withAlpha(60),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: colorScheme.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: colorScheme.secondary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    LucideIcons.wrench,
                    size: 18,
                    color: colorScheme.foreground,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.maintenanceType,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: colorScheme.foreground,
                        ),
                      ),
                      if (record.vehicleNumber.isNotEmpty)
                        Text(
                          record.vehicleNumber,
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.mutedForeground,
                            fontFamily: 'monospace',
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.card,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: colorScheme.border),
                  ),
                  child: Text(
                    record.formattedCost,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.foreground,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 24,
            runSpacing: 12,
            children: [
              _DetailField(
                label: 'Maintenance Date',
                value: record.maintenanceDate != null
                    ? dateFormat.format(record.maintenanceDate!)
                    : '—',
              ),
              _DetailField(
                label: 'Workshop',
                value:
                    record.workshop != null &&
                        record.workshop!.trim().isNotEmpty
                    ? record.workshop!.trim()
                    : 'Not specified',
                muted:
                    record.workshop == null || record.workshop!.trim().isEmpty,
              ),
              _DetailField(
                label: 'Vendor',
                value: record.vendor != null && record.vendor!.trim().isNotEmpty
                    ? record.vendor!.trim()
                    : 'Not specified',
                muted: record.vendor == null || record.vendor!.trim().isEmpty,
              ),
              _DetailField(
                label: 'Logged At',
                value: record.createdAt != null
                    ? dateTimeFormat.format(record.createdAt!)
                    : '—',
                muted: record.createdAt == null,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Notes',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: colorScheme.mutedForeground,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colorScheme.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: colorScheme.border),
            ),
            child: Text(
              record.notes != null && record.notes!.trim().isNotEmpty
                  ? record.notes!.trim()
                  : 'No notes recorded.',
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: record.notes != null && record.notes!.trim().isNotEmpty
                    ? colorScheme.foreground
                    : colorScheme.mutedForeground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailField extends StatelessWidget {
  final String label;
  final String value;
  final bool muted;

  const _DetailField({
    required this.label,
    required this.value,
    this.muted = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: colorScheme.mutedForeground,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: muted ? colorScheme.mutedForeground : colorScheme.foreground,
          ),
        ),
      ],
    );
  }
}
