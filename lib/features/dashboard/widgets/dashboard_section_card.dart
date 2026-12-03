import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/shared/widgets/app_state_views.dart';

class DashboardSectionCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry contentPadding;

  const DashboardSectionCard({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    required this.child,
    this.contentPadding = const EdgeInsets.all(20),
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;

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
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.foreground,
                          letterSpacing: -0.2,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.mutedForeground,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 12),
                  Flexible(flex: 0, child: trailing!),
                ],
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: colorScheme.border),
          Padding(padding: contentPadding, child: child),
        ],
      ),
    );
  }
}

class DashboardAsyncSection<T> extends StatelessWidget {
  final AsyncValue<T> value;
  final String loadingMessage;
  final String errorTitle;
  final VoidCallback onRetry;
  final Widget Function(T data) dataBuilder;

  const DashboardAsyncSection({
    super.key,
    required this.value,
    required this.loadingMessage,
    required this.errorTitle,
    required this.onRetry,
    required this.dataBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return value.when(
      loading: () => AppLoadingState(message: loadingMessage),
      error: (error, _) => AppErrorState(
        title: errorTitle,
        message: error.toString(),
        onRetry: onRetry,
      ),
      data: dataBuilder,
    );
  }
}
