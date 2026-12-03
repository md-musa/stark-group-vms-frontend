import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/core/network/api_exception.dart';
import 'package:frontend/features/dashboard/providers/dashboard_providers.dart';
import 'package:frontend/features/drivers/models/create_driver_request.dart';
import 'package:frontend/features/drivers/models/driver.dart';
import 'package:frontend/features/drivers/models/driver_status.dart';
import 'package:frontend/features/drivers/models/update_driver_request.dart';
import 'package:frontend/features/drivers/providers/driver_providers.dart';
import 'package:frontend/features/drivers/repositories/driver_repository.dart';
import 'package:frontend/features/vehicles/providers/vehicle_providers.dart';

class DriverForm extends ConsumerStatefulWidget {
  final Driver? initialDriver;
  final VoidCallback? onCancel;
  final void Function(Driver driver)? onSuccess;
  final bool isDialog;

  const DriverForm({
    super.key,
    this.initialDriver,
    this.onCancel,
    this.onSuccess,
    this.isDialog = false,
  });

  bool get isEditing => initialDriver != null;

  @override
  ConsumerState<DriverForm> createState() => _DriverFormState();
}

class _DriverFormState extends ConsumerState<DriverForm> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _licenseController;
  late final TextEditingController _expiryController;
  late final TextEditingController _addressController;

  DriverStatus _selectedStatus = DriverStatus.active;
  DateTime? _parsedExpiryDate;

  bool _isSubmitting = false;
  String? _globalError;

  String? _nameError;
  String? _phoneError;
  String? _emailError;
  String? _licenseError;
  String? _expiryError;
  String? _addressError;

  @override
  void initState() {
    super.initState();
    final d = widget.initialDriver;
    _nameController = TextEditingController(text: d?.name ?? '');
    _phoneController = TextEditingController(text: d?.phone ?? '');
    _emailController = TextEditingController(text: d?.email ?? '');
    _licenseController = TextEditingController(text: d?.licenseNumber ?? '');
    _expiryController = TextEditingController(
      text: d?.licenseExpiryDate != null
          ? DateFormat('yyyy-MM-dd').format(d!.licenseExpiryDate!)
          : '',
    );
    _addressController = TextEditingController(text: d?.address ?? '');
    _selectedStatus = d?.status ?? DriverStatus.active;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _licenseController.dispose();
    _expiryController.dispose();
    _addressController.dispose();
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

  bool _validateForm() {
    bool isValid = true;
    _parsedExpiryDate = null;

    setState(() {
      _globalError = null;
      _nameError = null;
      _phoneError = null;
      _emailError = null;
      _licenseError = null;
      _expiryError = null;
      _addressError = null;

      final name = _nameController.text.trim();
      if (name.isEmpty) {
        _nameError = 'Driver name is required';
        isValid = false;
      } else if (name.length > 100) {
        _nameError = 'Driver name must not exceed 100 characters';
        isValid = false;
      }

      final phone = _phoneController.text.trim();
      if (phone.isEmpty) {
        _phoneError = 'Phone number is required';
        isValid = false;
      } else if (phone.length > 20) {
        _phoneError = 'Phone number must not exceed 20 characters';
        isValid = false;
      } else if (!RegExp(r'^(?=.*\d)[0-9+\-() ]+$').hasMatch(phone)) {
        _phoneError = 'Phone contains invalid characters';
        isValid = false;
      }

      final email = _emailController.text.trim();
      if (email.isNotEmpty) {
        if (email.length > 150) {
          _emailError = 'Email must not exceed 150 characters';
          isValid = false;
        } else if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
          _emailError = 'Please enter a valid email address';
          isValid = false;
        }
      }

      final license = _licenseController.text.trim();
      if (license.isEmpty) {
        _licenseError = 'License number is required';
        isValid = false;
      } else if (license.length > 50) {
        _licenseError = 'License number must not exceed 50 characters';
        isValid = false;
      }

      final expiryText = _expiryController.text.trim();
      if (expiryText.isNotEmpty) {
        final parsed = _parseStrictIsoDate(expiryText);
        if (parsed == null) {
          _expiryError = 'Use YYYY-MM-DD format (e.g. 2028-06-30)';
          isValid = false;
        } else {
          _parsedExpiryDate = parsed;
        }
      }

      final address = _addressController.text.trim();
      if (address.length > 255) {
        _addressError = 'Address must not exceed 255 characters';
        isValid = false;
      }
    });

    return isValid;
  }

  Future<void> _pickExpiryDate() async {
    final now = DateTime.now();
    final current =
        _parseStrictIsoDate(_expiryController.text.trim()) ??
        DateTime(now.year + 1, now.month, now.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(1980),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() {
        _expiryController.text = DateFormat('yyyy-MM-dd').format(picked);
        _expiryError = null;
      });
    }
  }

  Future<void> _handleSubmit() async {
    if (_isSubmitting || !_validateForm()) return;

    setState(() {
      _isSubmitting = true;
      _globalError = null;
    });

    final repository = ref.read(driverRepositoryProvider);
    final emailText = _emailController.text.trim();
    final addressText = _addressController.text.trim();

    try {
      Driver result;

      if (widget.isEditing) {
        final request = UpdateDriverRequest(
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          email: emailText.isNotEmpty ? emailText : null,
          licenseNumber: _licenseController.text.trim(),
          licenseExpiryDate: _parsedExpiryDate,
          address: addressText.isNotEmpty ? addressText : null,
          status: _selectedStatus,
        );

        result = await repository.updateDriver(
          widget.initialDriver!.id,
          request,
        );

        ref.invalidate(driverListProvider);
        ref.invalidate(driverDetailProvider(result.id));
        ref.invalidate(vehicleListProvider);
        ref.invalidate(dashboardSummaryProvider);

        if (mounted) {
          ShadToaster.of(context).show(
            ShadToast(
              title: const Text('Driver Updated'),
              description: Text('${result.name} updated successfully.'),
            ),
          );
          widget.onSuccess?.call(result);
        }
      } else {
        final request = CreateDriverRequest(
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          email: emailText.isNotEmpty ? emailText : null,
          licenseNumber: _licenseController.text.trim(),
          licenseExpiryDate: _parsedExpiryDate,
          address: addressText.isNotEmpty ? addressText : null,
        );

        result = await repository.createDriver(request);

        ref.invalidate(driverListProvider);
        ref.invalidate(dashboardSummaryProvider);

        if (mounted) {
          ShadToaster.of(context).show(
            ShadToast(
              title: const Text('Driver Registered'),
              description: Text('${result.name} added successfully.'),
            ),
          );
          widget.onSuccess?.call(result);
        }
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;

        if (e.statusCode == 409) {
          final lower = e.message.toLowerCase();
          if (lower.contains('email')) {
            _emailError = e.message;
          } else {
            _licenseError = e.message;
          }
          _globalError = e.message;
        } else if (e.fieldErrors != null && e.fieldErrors!.isNotEmpty) {
          _nameError = e.fieldErrors!['name'];
          _phoneError = e.fieldErrors!['phone'];
          _emailError = e.fieldErrors!['email'];
          _licenseError = e.fieldErrors!['licenseNumber'];
          _expiryError = e.fieldErrors!['licenseExpiryDate'];
          _addressError = e.fieldErrors!['address'];
          _globalError = e.message;
        } else {
          _globalError = e.message;
        }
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
        : MediaQuery.sizeOf(context).width >= 600;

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
          _buildSectionTitle('Driver Information'),
          const SizedBox(height: 16),
          _buildTwoColumnRow(
            isDesktop: isDesktop,
            first: _buildInputItem(
              label: 'Full Name',
              isRequired: true,
              errorText: _nameError,
              child: ShadInput(
                controller: _nameController,
                placeholder: const Text('e.g. Rafiqul Islam'),
                onChanged: (_) {
                  if (_nameError != null) setState(() => _nameError = null);
                },
              ),
            ),
            second: _buildInputItem(
              label: 'Phone Number',
              isRequired: true,
              errorText: _phoneError,
              child: ShadInput(
                controller: _phoneController,
                placeholder: const Text('e.g. +880 1712-345678'),
                keyboardType: TextInputType.phone,
                onChanged: (_) {
                  if (_phoneError != null) setState(() => _phoneError = null);
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          _buildTwoColumnRow(
            isDesktop: isDesktop,
            first: _buildInputItem(
              label: 'Email Address',
              errorText: _emailError,
              child: ShadInput(
                controller: _emailController,
                placeholder: const Text('e.g. rafiq@starkgroup.com'),
                keyboardType: TextInputType.emailAddress,
                onChanged: (_) {
                  if (_emailError != null) setState(() => _emailError = null);
                },
              ),
            ),
            second: _buildInputItem(
              label: 'Address',
              errorText: _addressError,
              child: ShadInput(
                controller: _addressController,
                placeholder: const Text('e.g. Banani, Dhaka'),
                onChanged: (_) {
                  if (_addressError != null) {
                    setState(() => _addressError = null);
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: 24),
          _buildSectionTitle('License & Status'),
          const SizedBox(height: 16),
          _buildTwoColumnRow(
            isDesktop: isDesktop,
            first: _buildInputItem(
              label: 'License Number',
              isRequired: true,
              errorText: _licenseError,
              child: ShadInput(
                controller: _licenseController,
                placeholder: const Text('e.g. DL-2024-98123'),
                onChanged: (_) {
                  if (_licenseError != null) {
                    setState(() => _licenseError = null);
                  }
                },
              ),
            ),
            second: _buildInputItem(
              label: 'License Expiry Date',
              errorText: _expiryError,
              child: ShadInput(
                controller: _expiryController,
                placeholder: const Text('YYYY-MM-DD (optional)'),
                onChanged: (_) {
                  if (_expiryError != null) {
                    setState(() => _expiryError = null);
                  }
                },
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_expiryController.text.isNotEmpty)
                      GestureDetector(
                        onTap: () => setState(() {
                          _expiryController.clear();
                          _expiryError = null;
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
                      onTap: _pickExpiryDate,
                      child: const Padding(
                        padding: EdgeInsets.only(left: 4, right: 8),
                        child: Icon(
                          LucideIcons.calendar,
                          size: 16,
                          color: Color(0xFF71717A),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (widget.isEditing) ...[
            const SizedBox(height: 16),
            _buildInputItem(
              label: 'Status',
              isRequired: true,
              child: ShadSelect<DriverStatus>(
                initialValue: _selectedStatus,
                selectedOptionBuilder: (context, value) => Text(value.label),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedStatus = val);
                  }
                },
                options: DriverStatus.values
                    .map(
                      (status) => ShadOption<DriverStatus>(
                        value: status,
                        child: Text(status.label),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
          const SizedBox(height: 28),
          _buildBottomActionBar(),
        ],
      ),
    );
  }

  Widget _buildGlobalError() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
            size: 18,
            color: Color(0xFFDC2626),
          ),
          const SizedBox(width: 12),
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

  Widget _buildSectionTitle(String title) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: colorScheme.foreground,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 4),
        Container(height: 1, color: colorScheme.border.withAlpha(120)),
      ],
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
          const SizedBox(width: 16),
          Expanded(child: second),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [first, const SizedBox(height: 16), second],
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
                Text(widget.isEditing ? 'Save Changes' : 'Save Driver'),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
