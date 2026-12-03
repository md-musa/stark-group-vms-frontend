import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

enum DashboardStatTone { neutral, success, warning, danger, info }

class DashboardStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final DashboardStatTone tone;
  final String? subtitle;

  const DashboardStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.tone = DashboardStatTone.neutral,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final (iconBg, iconFg) = switch (tone) {
      DashboardStatTone.neutral => (
        colorScheme.secondary,
        colorScheme.foreground,
      ),
      DashboardStatTone.success => (
        const Color(0xFFF0FDF4),
        const Color(0xFF166534),
      ),
      DashboardStatTone.warning => (
        const Color(0xFFFFFBEB),
        const Color(0xFF92400E),
      ),
      DashboardStatTone.danger => (
        const Color(0xFFFEF2F2),
        const Color(0xFFDC2626),
      ),
      DashboardStatTone.info => (
        const Color(0xFFEFF6FF),
        const Color(0xFF1E40AF),
      ),
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colorScheme.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: iconFg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: colorScheme.mutedForeground,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.foreground,
                    letterSpacing: -0.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: 11,
                      color: colorScheme.mutedForeground,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DashboardStatsGrid extends StatelessWidget {
  final List<Widget> children;
  final int desktopColumns;

  const DashboardStatsGrid({
    super.key,
    required this.children,
    this.desktopColumns = 4,
  });

  @override
  Widget build(BuildContext context) {
    const double spacing = 12;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final int columns;
        if (maxWidth < 520) {
          columns = 1;
        } else if (maxWidth < 960) {
          columns = 2;
        } else {
          columns = desktopColumns.clamp(1, children.length);
        }

        final itemWidth =
            ((maxWidth - (spacing * (columns - 1))) / columns).clamp(
              0.0,
              maxWidth,
            );

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: children
              .map((child) => SizedBox(width: itemWidth, child: child))
              .toList(),
        );
      },
    );
  }
}
