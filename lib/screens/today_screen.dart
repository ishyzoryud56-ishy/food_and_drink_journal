import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/entry.dart';
import '../theme/app_theme.dart';
import '../viewmodels/journal_viewmodel.dart';
import '../widgets/custom_charts.dart';
import '../widgets/diary_header.dart';
import '../widgets/entry_card.dart';
import 'detail_screen.dart';


class TodayScreen extends StatelessWidget {
  const TodayScreen({
    super.key,
    required this.onJumpToDateJournal,
    required this.onOpenGoalsTab,
  });

  final ValueChanged<DateTime> onJumpToDateJournal;
  final VoidCallback onOpenGoalsTab;

  String _greeting(int hour) {
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  Future<void> _pickAnyDate(BuildContext context, DateTime initial) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000, 1, 1),
      lastDate: DateTime(2100, 12, 31),
      helpText: 'Select date to view journal',
      confirmText: 'Open date',
    );
    if (picked != null) {
      onJumpToDateJournal(dayOf(picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalViewModel>();
    final now = DateTime.now();
    final today = dayOf(now);
    final todayEntries = entriesForDay(journal.entries, today);
    final summary = DaySummary.fromEntries(todayEntries);
    final goals = journal.goals;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        if (journal.loading) const LinearProgressIndicator(),
        SyncStatusBanner(
          cached: journal.cached,
          hasPendingChanges: journal.hasPendingChanges,
          pendingCount: journal.pendingCount,
          readError: journal.readError,
          onRetry: journal.listen,
        ),
        DiaryCover(
          'Today’s Journal',
          fullDateLabel(today),
          badge: _greeting(now.hour),
          action: FilledButton.tonalIcon(
            onPressed: () => _pickAnyDate(context, journal.selectedDate),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.16),
              foregroundColor: AppColors.paper,
              visualDensity: VisualDensity.compact,
            ),
            icon: const Icon(Icons.calendar_month, size: 17),
            label: const Text('View Another Date'),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                HydrationRing(
                  currentMl: summary.totalVolumeMl,
                  targetMl: goals.waterTargetMl,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Daily Progress',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Water: ${summary.totalVolumeMl} / ${goals.waterTargetMl} ml',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        'Calories: ${summary.totalCalories} / ${goals.calorieTarget} kcal',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        'Meals: ${summary.mealCount} / ${goals.mealTarget}  ·  Drinks: ${summary.drinkCount}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: () => journal.quickAddWater(ml: 250),
                            style: FilledButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                            ),
                            icon:
                                const Icon(Icons.water_drop_outlined, size: 16),
                            label: const Text('+250 ml'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => journal.quickAddWater(ml: 500),
                            style: OutlinedButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                            ),
                            icon: const Icon(
                              Icons.local_drink_outlined,
                              size: 16,
                            ),
                            label: const Text('+500 ml'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Quick Shortcuts',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            TextButton.icon(
              onPressed: onOpenGoalsTab,
              icon: const Icon(Icons.tune, size: 16),
              label: const Text('Manage'),
            ),
          ],
        ),
        if (journal.presets.isEmpty)
          Card(
            child: ListTile(
              leading: const Icon(Icons.bookmark_add_outlined),
              title: const Text('Save your regular items'),
              subtitle: const Text(
                'Add shortcuts like Morning Tea or Lunch in the Goals tab for 1-tap logging.',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: onOpenGoalsTab,
            ),
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: journal.presets.map((preset) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    avatar: Icon(preset.kind.icon, size: 16),
                    label: Text(preset.name),
                    onPressed: () => journal.logFromPreset(preset),
                  ),
                );
              }).toList(),
            ),
          ),
        const SizedBox(height: 16),
        Text(
          'Today’s Entries (${todayEntries.length})',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 6),
        if (todayEntries.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    Icons.restaurant_menu,
                    size: 40,
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'No meals or drinks logged today yet',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Tap Add entry below to record a meal or drink, or tap +250 ml above to log water.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          )
        else
          ...occasions.expand((occ) {
            final group = todayEntries.where((e) => e.occasion == occ).toList();
            if (group.isEmpty) return const <Widget>[];
            return [
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 4),
                child: Text(
                  occ.toUpperCase(),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              ...group.map(
                (entry) => EntryCard(
                  entry: entry,
                  onToggleFavorite: () => journal.toggleFavorite(entry),
                  onDismissed: () => journal.deleteEntryWithUndo(entry),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => DetailScreen(entry.id),
                      ),
                    );
                  },
                ),
              ),
            ];
          }),
      ],
    );
  }
}
