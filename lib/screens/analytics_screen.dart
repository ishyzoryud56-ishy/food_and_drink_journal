import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/entry.dart';
import '../theme/app_theme.dart';
import '../viewmodels/journal_viewmodel.dart';
import '../widgets/custom_charts.dart';
import '../widgets/diary_header.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({
    super.key,
    required this.onInspectDate,
  });

  final ValueChanged<DateTime> onInspectDate;

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  DateTime _weekStart = mondayOf(DateTime.now());

  Future<void> _pickWeekDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _weekStart,
      firstDate: DateTime(2000, 1, 1),
      lastDate: DateTime(2100, 12, 31),
      helpText: 'Select any date to inspect its week',
    );
    if (picked != null) {
      setState(() => _weekStart = mondayOf(picked));
    }
  }

  Map<String, int> _rankCounts(Iterable<String> values) {
    final counts = <String, int>{};
    for (final raw in values) {
      final clean = raw.trim();
      if (clean.isEmpty) continue;
      counts[clean] = (counts[clean] ?? 0) + 1;
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Map.fromEntries(sorted.take(5));
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalViewModel>();
    final weekEntries = entriesForWeek(journal.entries, _weekStart);
    final summary = DaySummary.fromEntries(weekEntries);
    final avgFlavour =
        FlavourProfile.average(weekEntries.map((e) => e.flavour));
    final topTags = _rankCounts(weekEntries.map((e) => e.tag));
    final topVenues = _rankCounts(weekEntries.map((e) => e.venue));
    final goals = journal.goals;
    final weekEnd = offsetDay(_weekStart, 6);
    final rangeLabel =
        '${DateFormat('d MMM').format(_weekStart)} – ${DateFormat('d MMM yyyy').format(weekEnd)}';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        DiaryCover(
          'Weekly Insights',
          '${summary.mealCount} meals  ·  ${summary.drinkCount} drinks',
          badge: rangeLabel,
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Previous week',
                  onPressed: () =>
                      setState(() => _weekStart = offsetDay(_weekStart, -7)),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Center(
                    child: TextButton.icon(
                      onPressed: _pickWeekDate,
                      icon: const Icon(Icons.calendar_month, size: 17),
                      label: Text('Week of ${dateLabel(context, _weekStart)}'),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next week',
                  onPressed: () =>
                      setState(() => _weekStart = offsetDay(_weekStart, 7)),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _KpiCard(
                icon: Icons.water_drop_outlined,
                title: '${summary.totalVolumeMl} ml',
                subtitle:
                    'Avg ${(summary.totalVolumeMl / 7).round()} ml/day',
                accent: AppColors.hydration,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _KpiCard(
                icon: Icons.local_fire_department_outlined,
                title: '${summary.totalCalories} kcal',
                subtitle:
                    'Spent ${goals.currency}${summary.totalSpend.toStringAsFixed(2)}',
                accent: AppColors.rust,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: _KpiCard(
                icon: Icons.star_rounded,
                title: summary.totalEntries == 0
                    ? '—'
                    : '${summary.averageRating.toStringAsFixed(1)} ★',
                subtitle: '${summary.totalEntries} weekly records',
                accent: AppColors.honey,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _KpiCard(
                icon: Icons.bolt,
                title: '${journal.hydrationStreak} days',
                subtitle: 'Hydration goal streak',
                accent: AppColors.ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        WeeklyIntakeChart(
          weekStart: _weekStart,
          weekEntries: weekEntries,
          waterTargetMl: goals.waterTargetMl,
          onSelectDay: widget.onInspectDate,
        ),
        const SizedBox(height: 8),
        ...List.generate(7, (index) {
          final date = offsetDay(_weekStart, index);
          final dayEntries = entriesForDay(weekEntries, date);
          final daySum = DaySummary.fromEntries(dayEntries);
          final maxRef = weekEntries.isEmpty ? 1 : weekEntries.length;

          return Card(
            child: ListTile(
              onTap: () => widget.onInspectDate(date),
              title: Text('${weekdays[index]} · ${dateLabel(context, date)}'),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: (dayEntries.length / maxRef).clamp(0.0, 1.0),
                    color: AppColors.rust,
                    backgroundColor: AppColors.mint,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${daySum.mealCount} meals · ${daySum.drinkCount} drinks'
                    '${daySum.totalVolumeMl > 0 ? " · ${daySum.totalVolumeMl} ml" : ""}',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
              trailing: Text(
                '${dayEntries.length}',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
          );
        }),
        if (avgFlavour.hasValues) ...[
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    'Weekly Palate Balance · ${avgFlavour.dominantLabel}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 8),
                  FlavourRadarChart(profile: avgFlavour, size: 205),
                ],
              ),
            ),
          ),
        ],
        if (topTags.isNotEmpty || topVenues.isNotEmpty) ...[
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (topTags.isNotEmpty) ...[
                    Text(
                      'Top Tags This Week',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 8),
                    ...topTags.entries.map(
                      (e) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('#${e.key}'),
                            Text(
                              '${e.value} entries',
                              style: Theme.of(context).textTheme.labelMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (topTags.isNotEmpty && topVenues.isNotEmpty)
                    const Divider(height: 20),
                  if (topVenues.isNotEmpty) ...[
                    Text(
                      'Most Visited Venues',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 8),
                    ...topVenues.entries.map(
                      (e) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(e.key),
                            Text(
                              '${e.value} visits',
                              style: Theme.of(context).textTheme.labelMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: accent, size: 22),
            const SizedBox(height: 8),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 2),
            Text(subtitle, style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ),
    );
  }
}
