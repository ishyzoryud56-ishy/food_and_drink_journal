import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/entry.dart';
import '../theme/app_theme.dart';

/// Custom 5-axis sensory radar chart drawn with [CustomPainter] to visualise
/// a meal or drink's Sweet, Savoury, Spicy, Rich, and Refreshing profile.
class FlavourRadarChart extends StatelessWidget {
  const FlavourRadarChart({
    super.key,
    required this.profile,
    this.size = 210,
  });

  final FlavourProfile profile;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Flavour radar chart: ${profile.dominantLabel}',
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _FlavourRadarPainter(
            profile: profile,
            gridColor: scheme.onSurface.withValues(alpha: 0.16),
            labelColor: scheme.onSurface,
            fillColor: scheme.secondary.withValues(alpha: 0.28),
            strokeColor: scheme.secondary,
          ),
        ),
      ),
    );
  }
}

class _FlavourRadarPainter extends CustomPainter {
  const _FlavourRadarPainter({
    required this.profile,
    required this.gridColor,
    required this.labelColor,
    required this.fillColor,
    required this.strokeColor,
  });

  final FlavourProfile profile;
  final Color gridColor;
  final Color labelColor;
  final Color fillColor;
  final Color strokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 4);
    final maxRadius = math.min(size.width, size.height) * 0.33;
    final axes = profile.axes;
    const count = 5;

    final gridPaint = Paint()
      ..color = gridColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // Draw 5 concentric pentagon rings (scores 1..5).
    for (var ring = 1; ring <= 5; ring++) {
      final radius = maxRadius * (ring / 5);
      final path = Path();
      for (var i = 0; i < count; i++) {
        final point = _vertex(center, radius, i, count);
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }

    // Draw radial spokes and axis labels.
    for (var i = 0; i < count; i++) {
      final tip = _vertex(center, maxRadius, i, count);
      canvas.drawLine(center, tip, gridPaint);

      final labelPos = _vertex(center, maxRadius + 22, i, count);
      final tp = TextPainter(
        text: TextSpan(
          text: '${FlavourProfile.labels[i]} (${axes[i]})',
          style: TextStyle(
            color: labelColor,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      tp.paint(
        canvas,
        Offset(labelPos.dx - tp.width / 2, labelPos.dy - tp.height / 2),
      );
    }

    // Draw active flavour polygon.
    final dataPath = Path();
    final points = <Offset>[];
    for (var i = 0; i < count; i++) {
      final normalized = (axes[i].clamp(0, 5)) / 5.0;
      final r = math.max(normalized * maxRadius, 3.0);
      final pt = _vertex(center, r, i, count);
      points.add(pt);
      if (i == 0) {
        dataPath.moveTo(pt.dx, pt.dy);
      } else {
        dataPath.lineTo(pt.dx, pt.dy);
      }
    }
    dataPath.close();

    canvas.drawPath(
      dataPath,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      dataPath,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    final dotPaint = Paint()..color = strokeColor;
    for (final pt in points) {
      canvas.drawCircle(pt, 3.6, dotPaint);
    }
  }

  Offset _vertex(Offset center, double radius, int index, int total) {
    final angle = -math.pi / 2 + (2 * math.pi * index / total);
    return Offset(
      center.dx + radius * math.cos(angle),
      center.dy + radius * math.sin(angle),
    );
  }

  @override
  bool shouldRepaint(covariant _FlavourRadarPainter oldDelegate) =>
      oldDelegate.profile != profile ||
      oldDelegate.labelColor != labelColor ||
      oldDelegate.strokeColor != strokeColor;
}

/// Animated dual concentric ring gauge drawn via [CustomPainter] showing:
/// - Outer ring: Daily Hydration (`volumeMl / waterTargetMl`)
/// - Inner ring: Daily Calorie or Meal Intake (`calories / calorieTarget`)
class HydrationGaugeRing extends StatelessWidget {
  const HydrationGaugeRing({
    super.key,
    required this.currentMl,
    required this.targetMl,
    required this.currentCalories,
    required this.targetCalories,
    this.size = 132,
  });

  final int currentMl;
  final int targetMl;
  final int currentCalories;
  final int targetCalories;
  final double size;

  @override
  Widget build(BuildContext context) {
    final waterProgress =
        targetMl <= 0 ? 0.0 : (currentMl / targetMl).clamp(0.0, 1.0);
    final calorieProgress = targetCalories <= 0
        ? 0.0
        : (currentCalories / targetCalories).clamp(0.0, 1.0);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final waterColor =
        isDark ? AppColors.darkHydration : AppColors.hydration;
    final mealColor = isDark ? AppColors.darkRust : AppColors.rust;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeOutCubic,
      builder: (context, factor, _) {
        final pct = (waterProgress * 100).round();
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _DualRingPainter(
              outerProgress: waterProgress * factor,
              innerProgress: calorieProgress * factor,
              outerColor: waterColor,
              innerColor: mealColor,
              trackColor: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.10),
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.water_drop, size: 18, color: waterColor),
                  Text(
                    '$pct%',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  Text(
                    '$currentMl ml',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DualRingPainter extends CustomPainter {
  const _DualRingPainter({
    required this.outerProgress,
    required this.innerProgress,
    required this.outerColor,
    required this.innerColor,
    required this.trackColor,
  });

  final double outerProgress;
  final double innerProgress;
  final Color outerColor;
  final Color innerColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width / 2 - 8;
    final innerRadius = outerRadius - 14;
    const startAngle = -math.pi / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, outerRadius, trackPaint);
    canvas.drawCircle(center, innerRadius, trackPaint..strokeWidth = 7);

    if (outerProgress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: outerRadius),
        startAngle,
        2 * math.pi * outerProgress,
        false,
        Paint()
          ..color = outerColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round,
      );
    }

    if (innerProgress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: innerRadius),
        startAngle,
        2 * math.pi * innerProgress,
        false,
        Paint()
          ..color = innerColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DualRingPainter oldDelegate) =>
      oldDelegate.outerProgress != outerProgress ||
      oldDelegate.innerProgress != innerProgress ||
      oldDelegate.outerColor != outerColor;
}

/// Interactive 7-day custom dual-bar chart comparing daily Meals and Drinks
/// and allowing one-tap drill-down into any day's journal.
class WeeklyIntakeChart extends StatelessWidget {
  const WeeklyIntakeChart({
    super.key,
    required this.weekStart,
    required this.weekEntries,
    required this.waterTargetMl,
    required this.onSelectDay,
  });

  final DateTime weekStart;
  final List<Entry> weekEntries;
  final int waterTargetMl;
  final ValueChanged<DateTime> onSelectDay;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mealColor = isDark ? AppColors.darkRust : AppColors.rust;
    final drinkColor = isDark ? AppColors.darkHydration : AppColors.hydration;

    final daily = List.generate(7, (i) {
      final date = offsetDay(weekStart, i);
      final summary = DaySummary.fromEntries(entriesForDay(weekEntries, date));
      return (date: date, summary: summary);
    });

    final maxCount = daily.fold<int>(
      2,
      (maxVal, item) => math.max(
        maxVal,
        math.max(item.summary.mealCount, item.summary.drinkCount),
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Daily Meals vs Drinks',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                Text(
                  'Tap any day to open',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 150,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(7, (i) {
                  final item = daily[i];
                  final mealRatio = item.summary.mealCount / maxCount;
                  final drinkRatio = item.summary.drinkCount / maxCount;
                  final metWater = waterTargetMl > 0 &&
                      item.summary.totalVolumeMl >= waterTargetMl;

                  return Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => onSelectDay(item.date),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (metWater)
                              Icon(Icons.water_drop, size: 13, color: drinkColor)
                            else
                              const SizedBox(height: 13),
                            const SizedBox(height: 4),
                            Expanded(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    _AnimatedBar(
                                      heightFactor: mealRatio,
                                      color: mealColor,
                                    ),
                                    const SizedBox(width: 3),
                                    _AnimatedBar(
                                      heightFactor: drinkRatio,
                                      color: drinkColor,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              weekdays[i],
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              '${item.date.day}',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 16,
              children: [
                _ChartKey(color: mealColor, label: 'Meals'),
                _ChartKey(color: drinkColor, label: 'Drinks'),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.water_drop, size: 13, color: drinkColor),
                    const SizedBox(width: 4),
                    Text(
                      'Hydration goal met',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedBar extends StatelessWidget {
  const _AnimatedBar({required this.heightFactor, required this.color});
  final double heightFactor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxH = constraints.maxHeight;
        final h = heightFactor <= 0 ? 4.0 : math.max(8.0, maxH * heightFactor);
        return AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          width: 10,
          height: h,
          decoration: BoxDecoration(
            color: heightFactor <= 0 ? color.withValues(alpha: 0.18) : color,
            borderRadius: BorderRadius.circular(5),
          ),
        );
      },
    );
  }
}

class _ChartKey extends StatelessWidget {
  const _ChartKey({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
