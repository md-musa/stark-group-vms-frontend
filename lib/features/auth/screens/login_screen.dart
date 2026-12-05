import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/features/auth/providers/auth_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  final String? redirectTo;

  const LoginScreen({super.key, this.redirectTo});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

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

  bool _validateInputs() {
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
      passErr = 'Password is required.';
    }

    setState(() {
      _emailError = emailErr;
      _passwordError = passErr;
    });

    return emailErr == null && passErr == null;
  }

  Future<void> _submit() async {
    ref.read(authProvider.notifier).clearError();
    if (!_validateInputs()) return;

    final success = await ref
        .read(authProvider.notifier)
        .login(_emailController.text.trim(), _passwordController.text);
    if (success && mounted) {
      final target = widget.redirectTo;
      final safeTarget =
          target != null &&
              target.startsWith('/') &&
              !target.startsWith('/login') &&
              !target.startsWith('/session-check')
          ? target
          : '/dashboard';
      context.go(safeTarget);
    }
  }

  void _fillDemoCredentials(DemoCredentialsConfig demo) {
    ref.read(authProvider.notifier).clearError();
    setState(() {
      _emailController.text = demo.email;
      _passwordController.text = demo.password;
      _emailError = null;
      _passwordError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final authState = ref.watch(authProvider);
    final demoConfig = ref.watch(demoCredentialsConfigProvider);
    final showDemoSection =
        demoConfig.enabled &&
        demoConfig.email.isNotEmpty &&
        demoConfig.password.isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: colorScheme.card,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: colorScheme.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: colorScheme.primary,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Center(
                                child: Icon(
                                  LucideIcons.truck,
                                  size: 20,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Fleetora',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      color: colorScheme.foreground,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                  Text(
                                    'Vehicle Management System',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colorScheme.mutedForeground,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Sign in to your account',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.foreground,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Enter your administrator email and password.',
                          style: TextStyle(
                            fontSize: 13,
                            color: colorScheme.mutedForeground,
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (authState.errorMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: const Color(0xFFFECACA),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 1),
                                  child: Icon(
                                    LucideIcons.circleAlert,
                                    size: 16,
                                    color: Color(0xFFDC2626),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    authState.errorMessage!,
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
                          'Email',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: colorScheme.foreground,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ShadInput(
                          key: const ValueKey('login-email-input'),
                          controller: _emailController,
                          placeholder: const Text('admin@fleetora.local'),
                          keyboardType: TextInputType.emailAddress,
                          onChanged: (_) {
                            if (_emailError != null) {
                              setState(() => _emailError = null);
                            }
                          },
                          onSubmitted: (_) => _submit(),
                        ),
                        if (_emailError != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            _emailError!,
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.destructive,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Text(
                          'Password',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: colorScheme.foreground,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: ShadInput(
                                key: const ValueKey('login-password-input'),
                                controller: _passwordController,
                                placeholder: const Text('Enter your password'),
                                obscureText: _obscurePassword,
                                onChanged: (_) {
                                  if (_passwordError != null) {
                                    setState(() => _passwordError = null);
                                  }
                                },
                                onSubmitted: (_) => _submit(),
                              ),
                            ),
                            const SizedBox(width: 6),
                            ShadButton.outline(
                              key: const ValueKey('toggle-password-visibility'),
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
                        if (_passwordError != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            _passwordError!,
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.destructive,
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        ShadButton(
                          key: const ValueKey('login-submit-button'),
                          onPressed: authState.isSubmitting ? null : _submit,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (authState.isSubmitting) ...[
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Text('Signing In...'),
                              ] else ...[
                                const Icon(LucideIcons.logIn, size: 16),
                                const SizedBox(width: 8),
                                const Text('Sign In'),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (showDemoSection) ...[
                    const SizedBox(height: 16),
                    Container(
                      key: const ValueKey('demo-credentials-section'),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colorScheme.card,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: colorScheme.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                LucideIcons.info,
                                size: 15,
                                color: colorScheme.mutedForeground,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Demo Credentials',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: colorScheme.foreground,
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.secondary,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'DEV ONLY',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: colorScheme.mutedForeground,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Email: ${demoConfig.email}',
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.mutedForeground,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Password: ${demoConfig.password}',
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.mutedForeground,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ShadButton.outline(
                            key: const ValueKey('use-demo-credentials-button'),
                            size: ShadButtonSize.sm,
                            onPressed: authState.isSubmitting
                                ? null
                                : () => _fillDemoCredentials(demoConfig),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(LucideIcons.sparkles, size: 14),
                                SizedBox(width: 6),
                                Text('Use Demo Credentials'),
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
          ),
        ),
      ),
    );
  }
}
