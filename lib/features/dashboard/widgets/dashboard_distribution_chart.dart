import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class DistributionDatum {
  final String label;
  final int value;
  final Color color;

  const DistributionDatum({
    required this.label,
    required this.value,
    required this.color,
  });
}

class DashboardDistributionChart extends StatelessWidget {
  final List<DistributionDatum> data;
  final String centerLabel;

  const DashboardDistributionChart({
    super.key,
    required this.data,
    required this.centerLabel,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final total = data.fold<int>(0, (sum, datum) => sum + datum.value);
    final chart = Semantics(
      label: '$centerLabel: $total total',
      child: SizedBox(
        width: 148,
        height: 148,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: const Size.square(148),
              painter: _DistributionPainter(data: data, total: total),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$total',
                  style: TextStyle(
                    fontSize: 24,
                    height: 1.1,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.6,
                    color: colorScheme.foreground,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  centerLabel,
                  style: TextStyle(
                    fontSize: 10,
                    color: colorScheme.mutedForeground,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    final legend = Column(
      mainAxisSize: MainAxisSize.min,
      children: data
          .map((datum) {
            final percent = total == 0
                ? 0
                : (datum.value / total * 100).round();
            return Tooltip(
              message: '${datum.label}: ${datum.value} ($percent%)',
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: datum.color,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        datum.label,
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.mutedForeground,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${datum.value}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.foreground,
                      ),
                    ),
                  ],
                ),
              ),
            );
          })
          .toList(growable: false),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (total == 0) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
            decoration: BoxDecoration(
              color: colorScheme.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: colorScheme.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  LucideIcons.info,
                  size: 16,
                  color: colorScheme.mutedForeground,
                ),
                const SizedBox(width: 8),
                Text(
                  'No status data yet',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.mutedForeground,
                  ),
                ),
              ],
            ),
          );
        }

        if (constraints.maxWidth < 390) {
          return Column(children: [chart, const SizedBox(height: 8), legend]);
        }

        return Row(
          children: [
            chart,
            const SizedBox(width: 20),
            Expanded(child: legend),
          ],
        );
      },
    );
  }
}

class _DistributionPainter extends CustomPainter {
  final List<DistributionDatum> data;
  final int total;

  const _DistributionPainter({required this.data, required this.total});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 18.0;
    final radius = (size.shortestSide - strokeWidth) / 2;
    final bounds = Rect.fromCircle(center: center, radius: radius);
    const gap = 0.045;
    var startAngle = -math.pi / 2;

    for (final datum in data) {
      if (datum.value <= 0 || total <= 0) continue;
      final sweep = datum.value / total * math.pi * 2;
      final paint = Paint()
        ..color = datum.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        bounds,
        startAngle + gap / 2,
        sweep > gap ? sweep - gap : 0.0,
        false,
        paint,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DistributionPainter oldDelegate) {
    return oldDelegate.total != total || oldDelegate.data != data;
  }
}

class MaintenancePeriodComparison extends StatelessWidget {
  final String label;
  final String totalLabel;
  final String currentLabel;
  final num total;
  final num current;
  final String Function(num value) formatValue;

  const MaintenancePeriodComparison({
    super.key,
    required this.label,
    required this.totalLabel,
    required this.currentLabel,
    required this.total,
    required this.current,
    required this.formatValue,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final fraction = total <= 0
        ? 0.0
        : (current / total).clamp(0.0, 1.0).toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.foreground,
                ),
              ),
            ),
            Text(
              formatValue(total),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: colorScheme.foreground,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 7,
            backgroundColor: colorScheme.muted,
            valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '$currentLabel ${formatValue(current)} of $totalLabel',
          style: TextStyle(fontSize: 11, color: colorScheme.mutedForeground),
        ),
      ],
    );
  }
}
