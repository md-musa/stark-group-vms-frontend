import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/features/documents/models/vehicle_document.dart';
import 'package:frontend/features/documents/providers/document_providers.dart';
import 'package:frontend/features/documents/repositories/document_repository.dart';
import 'package:frontend/features/documents/services/document_file_helper.dart';
import 'package:frontend/features/documents/widgets/document_expiry_badge.dart';
import 'package:frontend/shared/widgets/app_state_views.dart';

class DocumentPreviewDialog extends ConsumerStatefulWidget {
  final int documentId;

  const DocumentPreviewDialog({super.key, required this.documentId});

  @override
  ConsumerState<DocumentPreviewDialog> createState() =>
      _DocumentPreviewDialogState();
}

class _DocumentPreviewDialogState extends ConsumerState<DocumentPreviewDialog> {
  Uint8List? _previewBytes;
  bool _loadingBytes = false;
  String? _bytesError;
  bool _requestedBytes = false;

  Future<void> _loadPreviewBytes(VehicleDocument doc) async {
    if (_loadingBytes) return;
    setState(() {
      _loadingBytes = true;
      _bytesError = null;
    });

    try {
      final bytes = await ref
          .read(documentRepositoryProvider)
          .downloadDocument(doc.id);
      if (!mounted) return;
      setState(() {
        _previewBytes = bytes;
        _loadingBytes = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _bytesError = e.toString();
        _loadingBytes = false;
      });
    }
  }

  Future<void> _handleDownload(VehicleDocument doc) async {
    try {
      final bytes =
          _previewBytes ??
          await ref.read(documentRepositoryProvider).downloadDocument(doc.id);
      await ref
          .read(documentFileHelperProvider)
          .saveDownloadedBytes(bytes, doc.fileName, doc.mimeType);
    } catch (e) {
      if (!mounted) return;
      ShadToaster.of(context).show(
        ShadToast.destructive(
          title: const Text('Download Failed'),
          description: Text(e.toString()),
        ),
      );
    }
  }

  Future<void> _handleOpenInTab(VehicleDocument doc) async {
    try {
      final bytes =
          _previewBytes ??
          await ref.read(documentRepositoryProvider).downloadDocument(doc.id);
      await ref
          .read(documentFileHelperProvider)
          .openPreviewBytes(bytes, doc.fileName, doc.mimeType);
    } catch (e) {
      if (!mounted) return;
      ShadToaster.of(context).show(
        ShadToast.destructive(
          title: const Text('Preview Failed'),
          description: Text(e.toString()),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final docAsync = ref.watch(documentDetailProvider(widget.documentId));

    return ShadDialog(
      constraints: const BoxConstraints(maxWidth: 640),
      title: const Text('Document Details'),
      actions: [
        if (docAsync.valueOrNull != null)
          ShadButton(
            onPressed: () => _handleDownload(docAsync.valueOrNull!),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.download, size: 15),
                SizedBox(width: 6),
                Text('Download'),
              ],
            ),
          ),
        ShadButton.outline(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
      child: docAsync.when(
        loading: () =>
            const AppLoadingState(message: 'Loading document details...'),
        error: (error, _) => AppErrorState(
          title: 'Failed to load document details',
          message: error.toString(),
          onRetry: () => ref.invalidate(documentDetailProvider(widget.documentId)),
        ),
        data: (doc) {
          if (doc.isImage && !_requestedBytes) {
            _requestedBytes = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _loadPreviewBytes(doc);
            });
          }

          return _buildContent(context, doc);
        },
      ),
    );
  }

  Widget _buildContent(BuildContext context, VehicleDocument doc) {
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        doc.fileName,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.foreground,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    DocumentExpiryBadge(
                      status: doc.expiryStatus(),
                      daysRemaining: doc.daysUntilExpiry(),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 20,
                  runSpacing: 8,
                  children: [
                    _MetaItem(label: 'Type', value: doc.documentType.label),
                    _MetaItem(
                      label: 'Issue Date',
                      value: doc.issueDate != null
                          ? dateFormat.format(doc.issueDate!)
                          : '—',
                    ),
                    _MetaItem(
                      label: 'Expiry Date',
                      value: doc.expiryDate != null
                          ? dateFormat.format(doc.expiryDate!)
                          : '—',
                    ),
                    _MetaItem(
                      label: 'Uploaded',
                      value: doc.uploadedAt != null
                          ? dateTimeFormat.format(doc.uploadedAt!)
                          : '—',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (doc.isImage)
            _buildImagePreview(context, doc)
          else if (doc.isPdf)
            _buildPdfPreviewCard(context, doc),
        ],
      ),
    );
  }

  Widget _buildImagePreview(BuildContext context, VehicleDocument doc) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    if (_loadingBytes) {
      return const SizedBox(
        height: 220,
        child: AppLoadingState(message: 'Loading image preview...'),
      );
    }

    if (_bytesError != null) {
      return AppErrorState(
        title: 'Preview unavailable',
        message: _bytesError,
        onRetry: () => _loadPreviewBytes(doc),
      );
    }

    if (_previewBytes == null) {
      return const SizedBox.shrink();
    }

    return Container(
      constraints: const BoxConstraints(maxHeight: 320),
      decoration: BoxDecoration(
        color: colorScheme.secondary,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colorScheme.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.memory(
        _previewBytes!,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: Text('Unable to render image preview.')),
        ),
      ),
    );
  }

  Widget _buildPdfPreviewCard(BuildContext context, VehicleDocument doc) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colorScheme.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              LucideIcons.fileText,
              size: 20,
              color: Color(0xFFDC2626),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PDF Document',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.foreground,
                  ),
                ),
                Text(
                  'Open in a new browser tab or download to inspect.',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ShadButton.outline(
            size: ShadButtonSize.sm,
            onPressed: () => _handleOpenInTab(doc),
            child: const Text('Open PDF'),
          ),
        ],
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  final String label;
  final String value;

  const _MetaItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: colorScheme.mutedForeground,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            color: colorScheme.foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
