import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/entry.dart';
import '../theme/app_theme.dart';
import '../viewmodels/journal_viewmodel.dart';
import '../widgets/custom_charts.dart';
import '../widgets/diary_header.dart';
import 'editor_screen.dart';

class DetailScreen extends StatelessWidget {
  const DetailScreen(this.id, {super.key});

  final String id;

  Future<void> _confirmDelete(BuildContext context, Entry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete this entry?'),
          content: Text(
            'Remove "${entry.name}" from your journal? You can undo right after deleting.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Keep'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;
    final journal = context.read<JournalViewModel>();
    unawaited(journal.deleteEntryWithUndo(entry));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalViewModel>();
    final index = journal.entries.indexWhere((e) => e.id == id);
    final entry = index < 0 ? null : journal.entries[index];

    if (entry == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Entry details')),
        body: const Center(
          child: Text('This entry is no longer available.'),
        ),
      );
    }

    final syncStatus = entry.pending
        ? 'Pending sync'
        : journal.cached
            ? 'Cached copy'
            : 'Synced';
    final syncSubtitle = entry.pending
        ? 'Queued locally on this device; will upload automatically on reconnection.'
        : journal.cached
            ? 'Loaded from offline Firestore persistence.'
            : 'Acknowledged and stored in Cloud Firestore.';
    final currency = journal.goals.currency;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Entry details'),
        actions: [
          IconButton(
            tooltip: entry.isFavorite
                ? 'Remove from favourites'
                : 'Add to favourites',
            onPressed: () => journal.toggleFavorite(entry),
            icon: Icon(
              entry.isFavorite ? Icons.favorite : Icons.favorite_border,
              color: entry.isFavorite ? AppColors.berry : null,
            ),
          ),
          IconButton(
            tooltip: 'Edit entry',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => EntryEditorScreen(entry: entry),
                ),
              );
            },
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          DiaryCover(
            entry.name,
            '${entry.kind.label} · ${entry.occasion}',
            badge: '${entry.rating} / 5 ★ Rating',
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: Icon(
                entry.pending
                    ? Icons.cloud_upload_outlined
                    : journal.cached
                        ? Icons.cloud_off_outlined
                        : Icons.cloud_done_outlined,
                color: entry.pending ? AppColors.rust : AppColors.hydration,
              ),
              title: Text(
                syncStatus,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(syncSubtitle),
            ),
          ),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.event_outlined),
                  title: Text(fullDateLabel(entry.at)),
                  subtitle: Text(timeLabel(context, entry.at)),
                ),
                if (entry.venue.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.place_outlined),
                    title: Text(entry.venue),
                    subtitle: const Text('Venue / Place'),
                  ),
                if (entry.tag.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.sell_outlined),
                    title: Text(entry.tag),
                    subtitle: const Text('Category Tag'),
                  ),
              ],
            ),
          ),
          if (entry.calories > 0 || entry.volumeMl > 0 || entry.price > 0)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    if (entry.calories > 0)
                      _MetricStat(
                        icon: Icons.local_fire_department_outlined,
                        value: '${entry.calories} kcal',
                        label: 'Energy',
                      ),
                    if (entry.volumeMl > 0)
                      _MetricStat(
                        icon: Icons.water_drop_outlined,
                        value: '${entry.volumeMl} ml',
                        label: 'Volume',
                      ),
                    if (entry.price > 0)
                      _MetricStat(
                        icon: Icons.payments_outlined,
                        value: '$currency${entry.price.toStringAsFixed(2)}',
                        label: 'Cost',
                      ),
                  ],
                ),
              ),
            ),
          if (entry.flavour.hasValues)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      'Tasting Profile · ${entry.flavour.dominantLabel}',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 8),
                    FlavourRadarChart(profile: entry.flavour, size: 200),
                  ],
                ),
              ),
            ),
          if (entry.notes.isNotEmpty)
            Card(
              child: ListTile(
                leading: const Icon(Icons.edit_note),
                title: const Text(
                  'Tasting Notes',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(entry.notes),
                ),
              ),
            ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () => journal.logAgainToday(entry),
                  icon: const Icon(Icons.replay),
                  label: const Text('Log Again Today'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => journal.saveEntryAsPreset(entry),
                  icon: const Icon(Icons.bolt_outlined),
                  label: const Text('Save Preset'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => EntryEditorScreen(entry: entry),
                ),
              );
            },
            icon: const Icon(Icons.edit),
            label: const Text('Edit entry'),
          ),
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: () => _confirmDelete(context, entry),
            icon: Icon(
              Icons.delete_outline,
              color: Theme.of(context).colorScheme.error,
            ),
            label: Text(
              'Delete entry',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricStat extends StatelessWidget {
  const _MetricStat({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
