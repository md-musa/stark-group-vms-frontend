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

    final initials = user != null && user.email.isNotEmpty
        ? user.email.substring(0, user.email.length >= 2 ? 2 : 1).toUpperCase()
        : 'FL';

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
          if (user != null) ...[
            if (context.breakpoint >= ShadBreakpointLG(1024))
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      user.email,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.foreground,
                      ),
                    ),
                    Text(
                      user.role.label,
                      style: TextStyle(
                        fontSize: 10,
                        color: colorScheme.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          ShadTooltip(
            builder: (_) => Text(
              user != null ? '${user.email} (${user.role.label})' : 'Account',
            ),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: colorScheme.secondary,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  initials,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.foreground,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          ShadTooltip(
            builder: (_) => const Text('Sign Out'),
            child: ShadButton.ghost(
              key: const ValueKey('header-logout-button'),
              size: ShadButtonSize.sm,
              onPressed: () => ref.read(authProvider.notifier).logout(),
              child: const Icon(LucideIcons.logOut, size: 16),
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
