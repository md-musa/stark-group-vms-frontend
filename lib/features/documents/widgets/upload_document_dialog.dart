import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/core/network/api_exception.dart';
import 'package:frontend/features/dashboard/providers/dashboard_providers.dart';
import 'package:frontend/features/documents/models/document_type.dart';
import 'package:frontend/features/documents/models/upload_document_request.dart';
import 'package:frontend/features/documents/models/vehicle_document.dart';
import 'package:frontend/features/documents/providers/document_providers.dart';
import 'package:frontend/features/documents/repositories/document_repository.dart';
import 'package:frontend/features/documents/services/document_file_helper.dart';

class UploadDocumentDialog extends ConsumerStatefulWidget {
  final int vehicleId;
  final String vehicleNumber;
  final void Function(VehicleDocument document)? onUploaded;

  const UploadDocumentDialog({
    super.key,
    required this.vehicleId,
    required this.vehicleNumber,
    this.onUploaded,
  });

  @override
  ConsumerState<UploadDocumentDialog> createState() =>
      _UploadDocumentDialogState();
}

class _UploadDocumentDialogState extends ConsumerState<UploadDocumentDialog> {
  final TextEditingController _issueDateController = TextEditingController();
  final TextEditingController _expiryDateController = TextEditingController();

  DocumentType? _selectedType;
  SelectedDocumentFile? _selectedFile;

  DateTime? _parsedIssueDate;
  DateTime? _parsedExpiryDate;

  bool _isUploading = false;
  String? _globalError;
  String? _typeError;
  String? _issueDateError;
  String? _expiryDateError;
  String? _fileError;

  @override
  void dispose() {
    _issueDateController.dispose();
    _expiryDateController.dispose();
    super.dispose();
  }

  DateTime? _parseStrictIsoDate(String input) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(input);
    if (match == null) return null;
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final date = DateTime(year, month, day);
    if (date.year != year || date.month != month || date.day != day) {
      return null;
    }
    return date;
  }

  Future<void> _pickDate(
    TextEditingController controller, {
    required bool isExpiry,
  }) async {
    final now = DateTime.now();
    final initial =
        _parseStrictIsoDate(controller.text.trim()) ??
        (isExpiry ? DateTime(now.year + 1, now.month, now.day) : now);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1980),
      lastDate: DateTime(2100),
    );

    if (picked != null && mounted) {
      setState(() {
        controller.text = DateFormat('yyyy-MM-dd').format(picked);
        if (isExpiry) {
          _expiryDateError = null;
        } else {
          _issueDateError = null;
        }
      });
    }
  }

  Future<void> _pickFile() async {
    try {
      final helper = ref.read(documentFileHelperProvider);
      final picked = await helper.pickDocumentFile();
      if (picked == null || !mounted) return;

      final validationError = picked.validate();
      setState(() {
        _selectedFile = validationError == null ? picked : null;
        _fileError = validationError;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _fileError = 'Unable to read selected file: ${e.toString()}';
      });
    }
  }

  bool _validateForm() {
    bool isValid = true;
    _parsedIssueDate = null;
    _parsedExpiryDate = null;

    setState(() {
      _globalError = null;
      _typeError = null;
      _issueDateError = null;
      _expiryDateError = null;
      _fileError = null;

      if (_selectedType == null) {
        _typeError = 'Please select a document type';
        isValid = false;
      }

      final issueText = _issueDateController.text.trim();
      if (issueText.isNotEmpty) {
        final parsed = _parseStrictIsoDate(issueText);
        if (parsed == null) {
          _issueDateError = 'Use YYYY-MM-DD format';
          isValid = false;
        } else {
          _parsedIssueDate = parsed;
        }
      }

      final expiryText = _expiryDateController.text.trim();
      if (expiryText.isNotEmpty) {
        final parsed = _parseStrictIsoDate(expiryText);
        if (parsed == null) {
          _expiryDateError = 'Use YYYY-MM-DD format';
          isValid = false;
        } else {
          _parsedExpiryDate = parsed;
        }
      }

      if (_parsedIssueDate != null &&
          _parsedExpiryDate != null &&
          _parsedExpiryDate!.isBefore(_parsedIssueDate!)) {
        _expiryDateError = 'Expiry date must not be before issue date';
        isValid = false;
      }

      if (_selectedFile == null) {
        _fileError = 'Please select a document file (PDF, JPG, PNG, or WEBP)';
        isValid = false;
      } else {
        final err = _selectedFile!.validate();
        if (err != null) {
          _fileError = err;
          isValid = false;
        }
      }
    });

    return isValid;
  }

  Future<void> _handleUpload() async {
    if (_isUploading || !_validateForm()) return;

    setState(() {
      _isUploading = true;
      _globalError = null;
    });

    try {
      final repository = ref.read(documentRepositoryProvider);
      final uploaded = await repository.uploadDocument(
        widget.vehicleId,
        UploadDocumentRequest(
          documentType: _selectedType!,
          issueDate: _parsedIssueDate,
          expiryDate: _parsedExpiryDate,
          file: _selectedFile!,
        ),
      );

      ref.invalidate(vehicleDocumentsProvider(widget.vehicleId));
      ref.invalidate(dashboardSummaryProvider);
      ref.invalidate(documentExpirySummaryProvider);

      if (mounted) {
        Navigator.of(context).pop(uploaded);
        ShadToaster.of(context).show(
          ShadToast(
            title: const Text('Document Uploaded'),
            description: Text(
              '"${uploaded.fileName}" uploaded successfully.',
            ),
          ),
        );
        widget.onUploaded?.call(uploaded);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isUploading = false;
        _globalError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isUploading = false;
        _globalError = 'An unexpected error occurred while uploading.';
      });
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    return ShadDialog(
      constraints: const BoxConstraints(maxWidth: 560),
      title: Text('Upload Document (${widget.vehicleNumber})'),
      description: const Text(
        'Attach registration, tax token, insurance, fitness certificate, or other files (max 10 MB).',
      ),
      actions: [
        ShadButton.outline(
          enabled: !_isUploading,
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ShadButton(
          enabled: !_isUploading,
          onPressed: _handleUpload,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_isUploading) ...[
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 8),
                const Text('Uploading...'),
              ] else ...[
                const Icon(LucideIcons.upload, size: 16),
                const SizedBox(width: 6),
                const Text('Upload'),
              ],
            ],
          ),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_globalError != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFFCA5A5)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      LucideIcons.triangleAlert,
                      size: 16,
                      color: Color(0xFFDC2626),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _globalError!,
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
              const SizedBox(height: 14),
            ],
            _buildField(
              label: 'Document Type',
              isRequired: true,
              errorText: _typeError,
              child: ShadSelect<DocumentType>(
                initialValue: _selectedType,
                placeholder: const Text('Select document type'),
                selectedOptionBuilder: (context, value) => Text(value.label),
                onChanged: (val) => setState(() {
                  _selectedType = val;
                  _typeError = null;
                }),
                options: DocumentType.values
                    .map(
                      (type) => ShadOption<DocumentType>(
                        value: type,
                        child: Text(type.label),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildDateField(
                    label: 'Issue Date',
                    controller: _issueDateController,
                    errorText: _issueDateError,
                    onPick: () =>
                        _pickDate(_issueDateController, isExpiry: false),
                    onClear: () => setState(() {
                      _issueDateController.clear();
                      _issueDateError = null;
                    }),
                    onChanged: () {
                      if (_issueDateError != null) {
                        setState(() => _issueDateError = null);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildDateField(
                    label: 'Expiry Date',
                    controller: _expiryDateController,
                    errorText: _expiryDateError,
                    onPick: () =>
                        _pickDate(_expiryDateController, isExpiry: true),
                    onClear: () => setState(() {
                      _expiryDateController.clear();
                      _expiryDateError = null;
                    }),
                    onChanged: () {
                      if (_expiryDateError != null) {
                        setState(() => _expiryDateError = null);
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _buildField(
              label: 'Document File',
              isRequired: true,
              errorText: _fileError,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.muted.withAlpha(60),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _fileError != null
                        ? const Color(0xFFDC2626)
                        : colorScheme.border,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.fileText,
                      size: 18,
                      color: colorScheme.mutedForeground,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _selectedFile == null
                          ? Text(
                              'PDF, JPG, JPEG, PNG, or WEBP (max 10 MB)',
                              style: TextStyle(
                                fontSize: 12,
                                color: colorScheme.mutedForeground,
                              ),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _selectedFile!.fileName,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: colorScheme.foreground,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  _formatFileSize(_selectedFile!.sizeBytes),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: colorScheme.mutedForeground,
                                  ),
                                ),
                              ],
                            ),
                    ),
                    const SizedBox(width: 10),
                    ShadButton.outline(
                      size: ShadButtonSize.sm,
                      enabled: !_isUploading,
                      onPressed: _pickFile,
                      child: Text(
                        _selectedFile == null ? 'Choose File' : 'Change',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateField({
    required String label,
    required TextEditingController controller,
    required String? errorText,
    required VoidCallback onPick,
    required VoidCallback onClear,
    required VoidCallback onChanged,
  }) {
    return _buildField(
      label: label,
      errorText: errorText,
      child: ShadInput(
        controller: controller,
        placeholder: const Text('YYYY-MM-DD'),
        onChanged: (_) => onChanged(),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (controller.text.isNotEmpty)
              GestureDetector(
                onTap: onClear,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(
                    LucideIcons.x,
                    size: 14,
                    color: Color(0xFF71717A),
                  ),
                ),
              ),
            GestureDetector(
              onTap: onPick,
              child: const Padding(
                padding: EdgeInsets.only(left: 4, right: 8),
                child: Icon(
                  LucideIcons.calendar,
                  size: 15,
                  color: Color(0xFF71717A),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField({
    required String label,
    required Widget child,
    bool isRequired = false,
    String? errorText,
  }) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: colorScheme.foreground,
              ),
            ),
            if (isRequired)
              const Text(
                ' *',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFDC2626),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        child,
        if (errorText != null) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                LucideIcons.circleAlert,
                size: 12,
                color: Color(0xFFDC2626),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  errorText,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFDC2626),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
