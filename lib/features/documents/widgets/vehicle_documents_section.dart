import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/features/documents/models/document_expiry_status.dart';
import 'package:frontend/features/documents/models/vehicle_document.dart';
import 'package:frontend/features/documents/providers/document_providers.dart';
import 'package:frontend/features/documents/repositories/document_repository.dart';
import 'package:frontend/features/documents/services/document_file_helper.dart';
import 'package:frontend/features/documents/widgets/delete_document_dialog.dart';
import 'package:frontend/features/documents/widgets/document_expiry_badge.dart';
import 'package:frontend/features/documents/widgets/document_preview_dialog.dart';
import 'package:frontend/features/documents/widgets/upload_document_dialog.dart';
import 'package:frontend/shared/widgets/app_state_views.dart';

class VehicleDocumentsSection extends ConsumerWidget {
  final int vehicleId;
  final String vehicleNumber;

  const VehicleDocumentsSection({
    super.key,
    required this.vehicleId,
    required this.vehicleNumber,
  });

  void _openUploadDialog(BuildContext context) {
    showShadDialog(
      context: context,
      builder: (_) => UploadDocumentDialog(
        vehicleId: vehicleId,
        vehicleNumber: vehicleNumber,
      ),
    );
  }

  void _openPreviewDialog(BuildContext context, VehicleDocument doc) {
    showShadDialog(
      context: context,
      builder: (_) => DocumentPreviewDialog(documentId: doc.id),
    );
  }

  void _openDeleteDialog(BuildContext context, VehicleDocument doc) {
    showShadDialog(
      context: context,
      builder: (_) => DeleteDocumentDialog(document: doc),
    );
  }

  Future<void> _downloadDocument(
    BuildContext context,
    WidgetRef ref,
    VehicleDocument doc,
  ) async {
    try {
      final bytes = await ref
          .read(documentRepositoryProvider)
          .downloadDocument(doc.id);
      await ref
          .read(documentFileHelperProvider)
          .saveDownloadedBytes(bytes, doc.fileName, doc.mimeType);
    } catch (e) {
      if (!context.mounted) return;
      ShadToaster.of(context).show(
        ShadToast.destructive(
          title: const Text('Download Failed'),
          description: Text(e.toString()),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final documentsAsync = ref.watch(vehicleDocumentsProvider(vehicleId));

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colorScheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 560;
                final titleBlock = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Vehicle Documents',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.foreground,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Registration, tax token, insurance, fitness certificates, and expiry tracking.',
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.mutedForeground,
                      ),
                    ),
                  ],
                );

                final actions = Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ShadButton.outline(
                      size: ShadButtonSize.sm,
                      onPressed: () =>
                          ref.invalidate(vehicleDocumentsProvider(vehicleId)),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.refreshCw, size: 14),
                          SizedBox(width: 6),
                          Text('Refresh'),
                        ],
                      ),
                    ),
                    ShadButton(
                      size: ShadButtonSize.sm,
                      onPressed: () => _openUploadDialog(context),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.upload, size: 14),
                          SizedBox(width: 6),
                          Text('Upload Document'),
                        ],
                      ),
                    ),
                  ],
                );

                if (isCompact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [titleBlock, const SizedBox(height: 12), actions],
                  );
                }

                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: titleBlock),
                    const SizedBox(width: 12),
                    actions,
                  ],
                );
              },
            ),
          ),
          Divider(height: 1, thickness: 1, color: colorScheme.border),
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(8),
            ),
            child: documentsAsync.when(
              loading: () => const AppLoadingState(
                message: 'Loading vehicle documents...',
              ),
              error: (error, _) => AppErrorState(
                title: 'Failed to load documents',
                message: error.toString(),
                onRetry: () =>
                    ref.invalidate(vehicleDocumentsProvider(vehicleId)),
              ),
              data: (documents) {
                if (documents.isEmpty) {
                  return AppEmptyState(
                    icon: LucideIcons.fileText,
                    title: 'No documents uploaded',
                    description: 'Upload registration, tax token, insurance, or fitness certificate files for this vehicle.',
                    actionLabel: 'Upload Document',
                    actionIcon: LucideIcons.upload,
                    onAction: () => _openUploadDialog(context),
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ExpirySummaryStrip(documents: documents),
                    Divider(height: 1, thickness: 1, color: colorScheme.border),
                    _DocumentsTable(
                      documents: documents,
                      onPreview: (doc) => _openPreviewDialog(context, doc),
                      onDownload: (doc) => _downloadDocument(context, ref, doc),
                      onDelete: (doc) => _openDeleteDialog(context, doc),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpirySummaryStrip extends StatelessWidget {
  final List<VehicleDocument> documents;

  const _ExpirySummaryStrip({required this.documents});

  @override
  Widget build(BuildContext context) {
    final expiredCount = documents
        .where((d) => d.expiryStatus() == DocumentExpiryStatus.expired)
        .length;
    final expiringSoonCount = documents
        .where((d) => d.expiryStatus() == DocumentExpiryStatus.expiringSoon)
        .length;
    final validCount = documents
        .where((d) => d.expiryStatus() == DocumentExpiryStatus.valid)
        .length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        children: [
          _SummaryChip(
            label: '${documents.length} Total',
            bg: const Color(0xFFF4F4F5),
            fg: const Color(0xFF18181B),
            border: const Color(0xFFE4E4E7),
          ),
          if (expiredCount > 0)
            _SummaryChip(
              label: '$expiredCount Expired',
              bg: const Color(0xFFFEF2F2),
              fg: const Color(0xFFDC2626),
              border: const Color(0xFFFCA5A5),
            ),
          if (expiringSoonCount > 0)
            _SummaryChip(
              label: '$expiringSoonCount Expiring Soon',
              bg: const Color(0xFFFFFBEB),
              fg: const Color(0xFF92400E),
              border: const Color(0xFFFDE68A),
            ),
          _SummaryChip(
            label: '$validCount Valid',
            bg: const Color(0xFFF0FDF4),
            fg: const Color(0xFF166534),
            border: const Color(0xFFBBF7D0),
          ),
        ],
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  final Color border;

  const _SummaryChip({
    required this.label,
    required this.bg,
    required this.fg,
    required this.border,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}

class _DocumentsTable extends StatelessWidget {
  final List<VehicleDocument> documents;
  final ValueChanged<VehicleDocument> onPreview;
  final ValueChanged<VehicleDocument> onDownload;
  final ValueChanged<VehicleDocument> onDelete;

  const _DocumentsTable({
    required this.documents,
    required this.onPreview,
    required this.onDownload,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final dateFormat = DateFormat('MMM d, yyyy');

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 680) {
          return Column(
            children: [
              for (final doc in documents)
                _DocumentMobileCard(
                  document: doc,
                  onPreview: () => onPreview(doc),
                  onDownload: () => onDownload(doc),
                  onDelete: () => onDelete(doc),
                ),
            ],
          );
        }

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
              dataRowMinHeight: 54,
              dataRowMaxHeight: 56,
              headingRowHeight: 42,
              columns: [
                _buildColumn('Type', colorScheme),
                _buildColumn('File Name', colorScheme),
                _buildColumn('Issue Date', colorScheme),
                _buildColumn('Expiry Date', colorScheme),
                _buildColumn('Status', colorScheme),
                _buildColumn('Uploaded', colorScheme),
                _buildColumn('Actions', colorScheme),
              ],
              rows: documents.map((doc) {
                return DataRow(
                  cells: [
                    DataCell(
                      Text(
                        doc.documentType.label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.foreground,
                        ),
                      ),
                    ),
                    DataCell(
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 220),
                        child: Text(
                          doc.fileName,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: colorScheme.foreground,
                          ),
                        ),
                      ),
                    ),
                    DataCell(
                      Text(
                        doc.issueDate != null
                            ? dateFormat.format(doc.issueDate!)
                            : '—',
                        style: TextStyle(
                          fontSize: 13,
                          color: doc.issueDate != null
                              ? colorScheme.foreground
                              : colorScheme.mutedForeground,
                        ),
                      ),
                    ),
                    DataCell(
                      Text(
                        doc.expiryDate != null
                            ? dateFormat.format(doc.expiryDate!)
                            : '—',
                        style: TextStyle(
                          fontSize: 13,
                          color: doc.expiryDate != null
                              ? colorScheme.foreground
                              : colorScheme.mutedForeground,
                        ),
                      ),
                    ),
                    DataCell(
                      DocumentExpiryBadge(
                        status: doc.expiryStatus(),
                        daysRemaining: doc.daysUntilExpiry(),
                      ),
                    ),
                    DataCell(
                      Text(
                        doc.uploadedAt != null
                            ? dateFormat.format(doc.uploadedAt!)
                            : '—',
                        style: TextStyle(
                          fontSize: 13,
                          color: colorScheme.mutedForeground,
                        ),
                      ),
                    ),
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ShadTooltip(
                            builder: (_) => const Text('View & preview'),
                            child: ShadButton.ghost(
                              size: ShadButtonSize.sm,
                              onPressed: () => onPreview(doc),
                              child: const Icon(LucideIcons.eye, size: 16),
                            ),
                          ),
                          ShadTooltip(
                            builder: (_) => const Text('Download file'),
                            child: ShadButton.ghost(
                              size: ShadButtonSize.sm,
                              onPressed: () => onDownload(doc),
                              child: const Icon(LucideIcons.download, size: 16),
                            ),
                          ),
                          ShadTooltip(
                            builder: (_) => const Text('Delete document'),
                            child: ShadButton.ghost(
                              size: ShadButtonSize.sm,
                              onPressed: () => onDelete(doc),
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
              }).toList(),
            ),
          ),
        );
      },
    );
  }

  DataColumn _buildColumn(String label, ShadColorScheme colorScheme) {
    return DataColumn(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: colorScheme.mutedForeground,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class _DocumentMobileCard extends StatelessWidget {
  final VehicleDocument document;
  final VoidCallback onPreview;
  final VoidCallback onDownload;
  final VoidCallback onDelete;

  const _DocumentMobileCard({
    required this.document,
    required this.onPreview,
    required this.onDownload,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;
    final dateFormat = DateFormat('MMM d, yyyy');
    Widget dateLine(String label, DateTime? date) => Text(
      '$label · ${date == null ? '—' : dateFormat.format(date)}',
      style: TextStyle(fontSize: 11, color: colors.mutedForeground),
    );

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.card,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  document.documentType.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: colors.foreground,
                  ),
                ),
              ),
              DocumentExpiryBadge(
                status: document.expiryStatus(),
                daysRemaining: document.daysUntilExpiry(),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            document.fileName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: colors.mutedForeground),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 14,
            runSpacing: 5,
            children: [
              dateLine('Issued', document.issueDate),
              dateLine('Expires', document.expiryDate),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(height: 1),
          Align(
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _DocumentActionButton(
                  label: 'View & preview',
                  icon: LucideIcons.eye,
                  onPressed: onPreview,
                ),
                _DocumentActionButton(
                  label: 'Download file',
                  icon: LucideIcons.download,
                  onPressed: onDownload,
                ),
                _DocumentActionButton(
                  label: 'Delete document',
                  icon: LucideIcons.trash2,
                  color: colors.destructive,
                  onPressed: onDelete,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DocumentActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color? color;
  final VoidCallback onPressed;

  const _DocumentActionButton({
    required this.label,
    required this.icon,
    this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ShadTooltip(
      builder: (_) => Text(label),
      child: ShadButton.ghost(
        size: ShadButtonSize.sm,
        onPressed: onPressed,
        child: Icon(icon, size: 16, color: color),
      ),
    );
  }
}
