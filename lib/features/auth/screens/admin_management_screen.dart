import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/core/network/api_exception.dart';
import 'package:frontend/features/auth/models/auth_role.dart';
import 'package:frontend/features/auth/models/auth_user.dart';
import 'package:frontend/features/auth/providers/auth_providers.dart';
import 'package:frontend/shared/widgets/app_state_views.dart';

class AdminManagementScreen extends ConsumerStatefulWidget {
  const AdminManagementScreen({super.key});

  @override
  ConsumerState<AdminManagementScreen> createState() =>
      _AdminManagementScreenState();
}

class _AdminManagementScreenState extends ConsumerState<AdminManagementScreen> {
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _strongPasswordRegex = RegExp(
    r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[^A-Za-z\d\s])\S{8,128}$',
  );

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  String? _emailError;
  String? _passwordError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _validateForm() {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    String? emailErr;
    String? passErr;

    if (email.isEmpty) {
      emailErr = 'Email is required.';
    } else if (!_emailRegex.hasMatch(email)) {
      emailErr = 'Please enter a valid email address.';
    }

    if (password.isEmpty) {
      passErr = 'Initial password is required.';
    } else if (!_strongPasswordRegex.hasMatch(password)) {
      passErr = 'Password must be 8-128 chars with uppercase, lowercase, digit, special char, and no spaces.';
    }

    setState(() {
      _emailError = emailErr;
      _passwordError = passErr;
    });

    return emailErr == null && passErr == null;
  }

  Future<void> _submit() async {
    ref.read(adminCreationProvider.notifier).clearFeedback();
    if (!_validateForm()) return;

    final created = await ref
        .read(adminCreationProvider.notifier)
        .createAdmin(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
    if (created && mounted) {
      _emailController.clear();
      _passwordController.clear();
      setState(() {
        _emailError = null;
        _passwordError = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final authState = ref.watch(authProvider);

    if (!authState.isSuperAdmin) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: colorScheme.card,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: colorScheme.border),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    LucideIcons.shieldAlert,
                    size: 36,
                    color: Color(0xFFDC2626),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Access Denied',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.foreground,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Only Super Admins can view and create administrator accounts.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: colorScheme.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ShadButton.outline(
                    onPressed: () => context.go('/dashboard'),
                    child: const Text('Go to Dashboard'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final isMobile = context.breakpoint < ShadBreakpointMD(768);
    final createState = ref.watch(adminCreationProvider);
    final adminsAsync = ref.watch(adminUsersProvider);

    final emailFieldError = _emailError ?? createState.fieldErrors['email'];
    final passwordFieldError =
        _passwordError ?? createState.fieldErrors['password'];

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Admin Management',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: colorScheme.foreground,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Create and manage standard ADMIN accounts for Fleetora.',
            style: TextStyle(fontSize: 14, color: colorScheme.mutedForeground),
          ),
          const SizedBox(height: 24),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: colorScheme.card,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: colorScheme.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(LucideIcons.userPlus, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            'Create Admin Account',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.foreground,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'New accounts are provisioned with the ADMIN role.',
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.mutedForeground,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (createState.successMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFBBF7D0)),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                LucideIcons.circleCheck,
                                size: 16,
                                color: Color(0xFF16A34A),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  createState.successMessage!,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF166534),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (createState.errorMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFFECACA)),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                LucideIcons.circleAlert,
                                size: 16,
                                color: Color(0xFFDC2626),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  createState.errorMessage!,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF991B1B),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      Text(
                        'Admin Email',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: colorScheme.foreground,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ShadInput(
                        key: const ValueKey('admin-email-input'),
                        controller: _emailController,
                        placeholder: const Text('operator@fleetora.local'),
                        keyboardType: TextInputType.emailAddress,
                        onChanged: (_) {
                          if (_emailError != null) {
                            setState(() => _emailError = null);
                          }
                        },
                      ),
                      if (emailFieldError != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          emailFieldError,
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.destructive,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Text(
                        'Initial Password',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: colorScheme.foreground,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: ShadInput(
                              key: const ValueKey('admin-password-input'),
                              controller: _passwordController,
                              placeholder: const Text(
                                'Min 8 chars (upper, lower, digit, symbol)',
                              ),
                              obscureText: _obscurePassword,
                              onChanged: (_) {
                                if (_passwordError != null) {
                                  setState(() => _passwordError = null);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 6),
                          ShadButton.outline(
                            size: ShadButtonSize.sm,
                            onPressed: () {
                              setState(
                                () => _obscurePassword = !_obscurePassword,
                              );
                            },
                            child: Icon(
                              _obscurePassword
                                  ? LucideIcons.eye
                                  : LucideIcons.eyeOff,
                              size: 16,
                            ),
                          ),
                        ],
                      ),
                      if (passwordFieldError != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          passwordFieldError,
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.destructive,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      ShadButton(
                        key: const ValueKey('create-admin-submit-button'),
                        onPressed: createState.isSubmitting ? null : _submit,
                        child: Text(
                          createState.isSubmitting
                              ? 'Creating...'
                              : 'Create Admin',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: colorScheme.card,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: colorScheme.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(LucideIcons.shieldCheck, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            'Administrator Accounts',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.foreground,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      adminsAsync.when(
                        loading: () => const AppLoadingState(
                          message: 'Loading administrators...',
                        ),
                        error: (err, _) {
                          final msg = err is ApiException
                              ? err.message
                              : err.toString();
                          return AppErrorState(
                            title: err is ApiException && err.statusCode == 403
                                ? 'Access Restricted'
                                : 'Failed to load administrators',
                            message: msg,
                            onRetry: () => ref.invalidate(adminUsersProvider),
                          );
                        },
                        data: (users) => _AdminsList(users: users),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminsList extends StatelessWidget {
  final List<AuthUser> users;

  const _AdminsList({required this.users});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    if (users.isEmpty) {
      return Text(
        'No administrator accounts found.',
        style: TextStyle(fontSize: 13, color: colorScheme.mutedForeground),
      );
    }

    return Column(
      children: users.map((user) {
        final isSuper = user.role == AuthRole.superAdmin;
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colorScheme.background,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: colorScheme.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.email,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.foreground,
                      ),
                    ),
                    if (user.createdAt != null)
                      Text(
                        'Created ${DateFormat('yyyy-MM-dd').format(user.createdAt!)}',
                        style: TextStyle(
                          fontSize: 11,
                          color: colorScheme.mutedForeground,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isSuper
                      ? const Color(0xFFEEF2FF)
                      : colorScheme.secondary,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  user.role.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isSuper
                        ? const Color(0xFF4338CA)
                        : colorScheme.foreground,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
