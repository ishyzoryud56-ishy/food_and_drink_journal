import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/entry.dart';
import '../theme/app_theme.dart';

/// Simple circular progress ring drawn with [CustomPainter] showing daily
/// water intake percentage (`currentMl / targetMl`).
class HydrationRing extends StatelessWidget {
  const HydrationRing({
    super.key,
    required this.currentMl,
    required this.targetMl,
    this.size = 120,
  });

  final int currentMl;
  final int targetMl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final progress =
        targetMl <= 0 ? 0.0 : (currentMl / targetMl).clamp(0.0, 1.0);
    final pct = (progress * 100).round();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final waterColor = isDark ? AppColors.darkHydration : AppColors.hydration;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _HydrationRingPainter(
          progress: progress,
          activeColor: waterColor,
          trackColor:
              Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.12),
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
  }
}

class _HydrationRingPainter extends CustomPainter {
  const _HydrationRingPainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
  });

  final double progress;
  final Color activeColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;

    // 1. Background track circle
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10;
    canvas.drawCircle(center, radius, trackPaint);

    // 2. Active hydration arc starting from top (-90 degrees)
    if (progress > 0) {
      final arcPaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HydrationRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.activeColor != activeColor;
}

class _DayChartBucket {
  const _DayChartBucket(this.date, this.summary);
  final DateTime date;
  final DaySummary summary;
}

/// Interactive 7-day custom bar chart comparing daily Meals and Drinks.
/// Tapping any weekday opens that specific date in the journal.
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
      return _DayChartBucket(date, summary);
    });

    var maxCount = 2;
    for (final bucket in daily) {
      maxCount = math.max(maxCount, bucket.summary.mealCount);
      maxCount = math.max(maxCount, bucket.summary.drinkCount);
    }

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
                  'Tap a day to view',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 145,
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
                              Icon(Icons.water_drop,
                                  size: 13, color: drinkColor)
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
                                    _BarColumn(
                                      heightFactor: mealRatio,
                                      color: mealColor,
                                    ),
                                    const SizedBox(width: 3),
                                    _BarColumn(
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
                _ChartLegend(color: mealColor, label: 'Meals'),
                _ChartLegend(color: drinkColor, label: 'Drinks'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BarColumn extends StatelessWidget {
  const _BarColumn({required this.heightFactor, required this.color});
  final double heightFactor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxH = constraints.maxHeight;
        final h = heightFactor <= 0 ? 4.0 : math.max(8.0, maxH * heightFactor);
        return Container(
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

class _ChartLegend extends StatelessWidget {
  const _ChartLegend({required this.color, required this.label});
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
