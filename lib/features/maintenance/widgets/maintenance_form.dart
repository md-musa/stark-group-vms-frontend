import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/core/network/api_exception.dart';
import 'package:frontend/features/dashboard/providers/dashboard_providers.dart';
import 'package:frontend/features/maintenance/models/maintenance_record.dart';
import 'package:frontend/features/maintenance/models/maintenance_request.dart';
import 'package:frontend/features/maintenance/providers/maintenance_providers.dart';
import 'package:frontend/features/maintenance/repositories/maintenance_repository.dart';

class MaintenanceFormDialog extends StatelessWidget {
  final int vehicleId;
  final String vehicleNumber;
  final MaintenanceRecord? initialRecord;
  final void Function(MaintenanceRecord record)? onSuccess;

  const MaintenanceFormDialog({
    super.key,
    required this.vehicleId,
    required this.vehicleNumber,
    this.initialRecord,
    this.onSuccess,
  });

  @override
  Widget build(BuildContext context) {
    final isEditing = initialRecord != null;

    return ShadDialog(
      constraints: const BoxConstraints(maxWidth: 620),
      title: Text(
        isEditing
            ? 'Edit Maintenance ($vehicleNumber)'
            : 'Add Maintenance ($vehicleNumber)',
      ),
      description: Text(
        isEditing
            ? 'Update maintenance service details, cost, workshop, or vendor.'
            : 'Record a new maintenance service, repair, or inspection for this vehicle.',
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(top: 12),
          child: MaintenanceForm(
            vehicleId: vehicleId,
            initialRecord: initialRecord,
            isDialog: true,
            onCancel: () => Navigator.of(context).pop(),
            onSuccess: (record) {
              Navigator.of(context).pop(record);
              onSuccess?.call(record);
            },
          ),
        ),
      ),
    );
  }
}

class MaintenanceForm extends ConsumerStatefulWidget {
  final int vehicleId;
  final MaintenanceRecord? initialRecord;
  final VoidCallback? onCancel;
  final void Function(MaintenanceRecord record)? onSuccess;
  final bool isDialog;

  const MaintenanceForm({
    super.key,
    required this.vehicleId,
    this.initialRecord,
    this.onCancel,
    this.onSuccess,
    this.isDialog = false,
  });

  bool get isEditing => initialRecord != null;

  @override
  ConsumerState<MaintenanceForm> createState() => _MaintenanceFormState();
}

class _MaintenanceFormState extends ConsumerState<MaintenanceForm> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _typeController;
  late final TextEditingController _dateController;
  late final TextEditingController _costController;
  late final TextEditingController _workshopController;
  late final TextEditingController _vendorController;
  late final TextEditingController _notesController;

  DateTime? _parsedDate;
  double? _parsedCost;

  bool _isSubmitting = false;
  String? _globalError;

  String? _typeError;
  String? _dateError;
  String? _costError;
  String? _workshopError;
  String? _vendorError;
  String? _notesError;

  @override
  void initState() {
    super.initState();
    final record = widget.initialRecord;
    _typeController = TextEditingController(
      text: record?.maintenanceType ?? '',
    );
    _dateController = TextEditingController(
      text: record?.maintenanceDate != null
          ? DateFormat('yyyy-MM-dd').format(record!.maintenanceDate!)
          : '',
    );
    _costController = TextEditingController(
      text: record != null ? record.cost.toStringAsFixed(2) : '',
    );
    _workshopController = TextEditingController(text: record?.workshop ?? '');
    _vendorController = TextEditingController(text: record?.vendor ?? '');
    _notesController = TextEditingController(text: record?.notes ?? '');
  }

  @override
  void dispose() {
    _typeController.dispose();
    _dateController.dispose();
    _costController.dispose();
    _workshopController.dispose();
    _vendorController.dispose();
    _notesController.dispose();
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

  Future<void> _pickDate() async {
    final initial =
        _parseStrictIsoDate(_dateController.text.trim()) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1980),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() {
        _dateController.text = DateFormat('yyyy-MM-dd').format(picked);
        _dateError = null;
      });
    }
  }

  bool _validateForm() {
    bool isValid = true;
    _parsedDate = null;
    _parsedCost = null;

    setState(() {
      _globalError = null;
      _typeError = null;
      _dateError = null;
      _costError = null;
      _workshopError = null;
      _vendorError = null;
      _notesError = null;

      final type = _typeController.text.trim();
      if (type.isEmpty) {
        _typeError = 'Maintenance type is required';
        isValid = false;
      } else if (type.length > 100) {
        _typeError = 'Maintenance type must not exceed 100 characters';
        isValid = false;
      }

      final dateText = _dateController.text.trim();
      if (dateText.isEmpty) {
        _dateError = 'Maintenance date is required';
        isValid = false;
      } else {
        final parsed = _parseStrictIsoDate(dateText);
        if (parsed == null) {
          _dateError = 'Use YYYY-MM-DD format';
          isValid = false;
        } else {
          _parsedDate = parsed;
        }
      }

      final rawCost = _costController.text.trim().replaceAll(',', '');
      if (rawCost.isEmpty) {
        _costError = 'Cost is required';
        isValid = false;
      } else {
        final parsed = double.tryParse(rawCost);
        if (parsed == null || parsed.isNaN || parsed.isInfinite) {
          _costError = 'Enter a valid cost amount (e.g. 4500.50)';
          isValid = false;
        } else if (parsed < 0) {
          _costError = 'Cost must not be negative';
          isValid = false;
        } else if (!RegExp(r'^\d{1,10}(\.\d{1,2})?$').hasMatch(rawCost)) {
          _costError = 'Cost allows up to 10 digits and 2 decimal places';
          isValid = false;
        } else {
          _parsedCost = parsed;
        }
      }

      final workshop = _workshopController.text.trim();
      if (workshop.length > 150) {
        _workshopError = 'Workshop must not exceed 150 characters';
        isValid = false;
      }

      final vendor = _vendorController.text.trim();
      if (vendor.length > 150) {
        _vendorError = 'Vendor must not exceed 150 characters';
        isValid = false;
      }
    });

    return isValid;
  }

  Future<void> _handleSubmit() async {
    if (_isSubmitting || !_validateForm()) return;

    setState(() {
      _isSubmitting = true;
      _globalError = null;
    });

    final repository = ref.read(maintenanceRepositoryProvider);

    try {
      final MaintenanceRecord result;

      if (widget.isEditing) {
        result = await repository.updateMaintenanceRecord(
          widget.initialRecord!.id,
          UpdateMaintenanceRecordRequest(
            maintenanceType: _typeController.text.trim(),
            maintenanceDate: _parsedDate!,
            cost: _parsedCost!,
            workshop: _workshopController.text,
            vendor: _vendorController.text,
            notes: _notesController.text,
          ),
        );

        ref.invalidate(vehicleMaintenanceHistoryProvider(widget.vehicleId));
        ref.invalidate(maintenanceDetailProvider(result.id));
        ref.invalidate(dashboardSummaryProvider);
        ref.invalidate(maintenanceSummaryProvider);

        if (mounted) {
          ShadToaster.of(context).show(
            ShadToast(
              title: const Text('Maintenance Updated'),
              description: Text(
                '${result.maintenanceType} (${result.formattedCost}) updated.',
              ),
            ),
          );
          widget.onSuccess?.call(result);
        }
      } else {
        result = await repository.createMaintenanceRecord(
          widget.vehicleId,
          CreateMaintenanceRecordRequest(
            maintenanceType: _typeController.text.trim(),
            maintenanceDate: _parsedDate!,
            cost: _parsedCost!,
            workshop: _workshopController.text,
            vendor: _vendorController.text,
            notes: _notesController.text,
          ),
        );

        ref.invalidate(vehicleMaintenanceHistoryProvider(widget.vehicleId));
        ref.invalidate(dashboardSummaryProvider);
        ref.invalidate(maintenanceSummaryProvider);

        if (mounted) {
          ShadToaster.of(context).show(
            ShadToast(
              title: const Text('Maintenance Added'),
              description: Text(
                '${result.maintenanceType} (${result.formattedCost}) recorded.',
              ),
            ),
          );
          widget.onSuccess?.call(result);
        }
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        if (e.fieldErrors != null && e.fieldErrors!.isNotEmpty) {
          _typeError = e.fieldErrors!['maintenanceType'];
          _dateError = e.fieldErrors!['maintenanceDate'];
          _costError = e.fieldErrors!['cost'];
          _workshopError = e.fieldErrors!['workshop'];
          _vendorError = e.fieldErrors!['vendor'];
          _notesError = e.fieldErrors!['notes'];
        }
        _globalError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _globalError = 'An unexpected error occurred. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final breakpoint = context.breakpoint;
    final isDesktop = !widget.isDialog
        ? breakpoint >= ShadBreakpointLG(1024)
        : MediaQuery.sizeOf(context).width >= 560;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_globalError != null) ...[
            _buildGlobalError(),
            const SizedBox(height: 16),
          ],
          _buildInputItem(
            label: 'Maintenance Type',
            isRequired: true,
            errorText: _typeError,
            child: ShadInput(
              controller: _typeController,
              placeholder: const Text(
                'e.g. Oil Change, Brake Service, Tire Replacement',
              ),
              onChanged: (_) {
                if (_typeError != null) setState(() => _typeError = null);
              },
            ),
          ),
          const SizedBox(height: 14),
          _buildTwoColumnRow(
            isDesktop: isDesktop,
            first: _buildInputItem(
              label: 'Maintenance Date',
              isRequired: true,
              errorText: _dateError,
              child: ShadInput(
                controller: _dateController,
                placeholder: const Text('YYYY-MM-DD'),
                onChanged: (_) {
                  setState(() {
                    _dateError = null;
                  });
                },
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_dateController.text.isNotEmpty)
                      GestureDetector(
                        onTap: () => setState(() {
                          _dateController.clear();
                          _dateError = null;
                        }),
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
                      onTap: _pickDate,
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
            ),
            second: _buildInputItem(
              label: 'Cost',
              isRequired: true,
              errorText: _costError,
              child: ShadInput(
                controller: _costController,
                placeholder: const Text('e.g. 4500.50'),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                leading: const Padding(
                  padding: EdgeInsets.only(left: 10, right: 6),
                  child: Text(
                    'BDT',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF71717A),
                    ),
                  ),
                ),
                onChanged: (_) {
                  if (_costError != null) setState(() => _costError = null);
                },
              ),
            ),
          ),
          const SizedBox(height: 14),
          _buildTwoColumnRow(
            isDesktop: isDesktop,
            first: _buildInputItem(
              label: 'Workshop',
              errorText: _workshopError,
              child: ShadInput(
                controller: _workshopController,
                placeholder: const Text('e.g. Stark Auto Workshop'),
                onChanged: (_) {
                  if (_workshopError != null) {
                    setState(() => _workshopError = null);
                  }
                },
              ),
            ),
            second: _buildInputItem(
              label: 'Vendor',
              errorText: _vendorError,
              child: ShadInput(
                controller: _vendorController,
                placeholder: const Text('e.g. Navana Parts'),
                onChanged: (_) {
                  if (_vendorError != null) setState(() => _vendorError = null);
                },
              ),
            ),
          ),
          const SizedBox(height: 14),
          _buildInputItem(
            label: 'Notes',
            errorText: _notesError,
            child: ShadInput(
              controller: _notesController,
              minLines: 3,
              maxLines: 5,
              placeholder: const Text(
                'Service remarks, parts replaced, or technician observations...',
              ),
              onChanged: (_) {
                if (_notesError != null) setState(() => _notesError = null);
              },
            ),
          ),
          const SizedBox(height: 24),
          _buildBottomActionBar(),
        ],
      ),
    );
  }

  Widget _buildGlobalError() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(8),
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
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _globalError!,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFFB91C1C),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTwoColumnRow({
    required bool isDesktop,
    required Widget first,
    required Widget second,
  }) {
    if (isDesktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: first),
          const SizedBox(width: 14),
          Expanded(child: second),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [first, const SizedBox(height: 14), second],
    );
  }

  Widget _buildInputItem({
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

  Widget _buildBottomActionBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        ShadButton.outline(
          enabled: !_isSubmitting,
          onPressed: widget.onCancel,
          child: const Text('Cancel'),
        ),
        const SizedBox(width: 12),
        ShadButton(
          enabled: !_isSubmitting,
          onPressed: _handleSubmit,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_isSubmitting) ...[
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 8),
                Text(widget.isEditing ? 'Updating...' : 'Saving...'),
              ] else ...[
                const Icon(LucideIcons.check, size: 16),
                const SizedBox(width: 6),
                Text(widget.isEditing ? 'Save Changes' : 'Save Maintenance'),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
