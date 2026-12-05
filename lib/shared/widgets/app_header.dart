import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/features/auth/providers/auth_providers.dart';

class AppHeader extends ConsumerWidget {
  final VoidCallback? onMenuTap;

  const AppHeader({super.key, this.onMenuTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final routerState = GoRouterState.of(context);
    final pageTitle = _pageTitleFromLocation(routerState.uri.toString());
    final user = ref.watch(authProvider).user;
    final showUserRole = context.breakpoint >= ShadBreakpointLG(1024);

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: colorScheme.card,
        border: Border(bottom: BorderSide(color: colorScheme.border)),
      ),
      child: Row(
        children: [
          if (onMenuTap != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: ShadButton.ghost(
                onPressed: onMenuTap,
                size: ShadButtonSize.sm,
                child: const Icon(LucideIcons.menu, size: 18),
              ),
            ),
          Flexible(
            child: Text(
              pageTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: colorScheme.foreground,
                letterSpacing: -0.2,
              ),
            ),
          ),
          const Spacer(),
          if (user != null)
            ShadTooltip(
              builder: (_) => Text('${user.email} (${user.role.label})'),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: colorScheme.secondary,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      LucideIcons.userRound,
                      size: 17,
                      color: colorScheme.foreground,
                    ),
                  ),
                  const SizedBox(width: 9),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: showUserRole ? 210 : 126,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          user.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.foreground,
                          ),
                        ),
                        if (showUserRole)
                          Text(
                            user.role.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              color: colorScheme.mutedForeground,
                            ),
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

  String _pageTitleFromLocation(String location) {
    if (location.startsWith('/dashboard')) return 'Dashboard';
    if (location.contains('/drivers/') && location.endsWith('/edit')) {
      return 'Edit Driver';
    }
    if (location.startsWith('/drivers/new')) return 'Add Driver';
    if (location.startsWith('/drivers/')) return 'Driver Details';
    if (location.startsWith('/drivers')) return 'Drivers';
    if (location.contains('/vehicles/') && location.endsWith('/edit')) {
      return 'Edit Vehicle';
    }
    if (location.startsWith('/vehicles/new')) return 'Add Vehicle';
    if (location.startsWith('/vehicles/')) return 'Vehicle Details';
    if (location.startsWith('/vehicles')) return 'Vehicles';
    if (location.startsWith('/admins')) return 'Admin Management';
    if (location.startsWith('/settings')) return 'Settings';
    return 'Fleetora';
  }
}
