import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/core/network/api_exception.dart';
import 'package:frontend/features/dashboard/providers/dashboard_providers.dart';
import 'package:frontend/features/documents/models/vehicle_document.dart';
import 'package:frontend/features/documents/providers/document_providers.dart';
import 'package:frontend/features/documents/repositories/document_repository.dart';

class DeleteDocumentDialog extends ConsumerStatefulWidget {
  final VehicleDocument document;
  final VoidCallback? onDeleted;

  const DeleteDocumentDialog({
    super.key,
    required this.document,
    this.onDeleted,
  });

  @override
  ConsumerState<DeleteDocumentDialog> createState() =>
      _DeleteDocumentDialogState();
}

class _DeleteDocumentDialogState extends ConsumerState<DeleteDocumentDialog> {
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
          .read(documentRepositoryProvider)
          .deleteDocument(widget.document.id);

      ref.invalidate(vehicleDocumentsProvider(widget.document.vehicleId));
      ref.invalidate(dashboardSummaryProvider);
      ref.invalidate(documentExpirySummaryProvider);

      if (mounted) {
        Navigator.of(context).pop(true);
        ShadToaster.of(context).show(
          ShadToast(
            title: const Text('Document Deleted'),
            description: Text(
              '"${widget.document.fileName}" has been removed.',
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
        _errorMessage =
            'An unexpected error occurred while deleting the document.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;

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
          const Text('Delete Document'),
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
                    text: widget.document.fileName,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.foreground,
                    ),
                  ),
                  TextSpan(text: ' (${widget.document.documentType.label})?'),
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
