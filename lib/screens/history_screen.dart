import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/entry.dart';
import '../viewmodels/journal_viewmodel.dart';
import '../widgets/date_selector_bar.dart';
import '../widgets/diary_header.dart';
import '../widgets/entry_card.dart';
import 'detail_screen.dart';
import 'editor_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalViewModel>();
    final selectedDate = journal.selectedDate;
    final filter = journal.filter;
    final tags = journal.availableTags;
    final visibleEntries = journal.filteredHistoryEntries;
    final daySummary = journal.summaryForDay(selectedDate);
    final currency = journal.goals.currency;

    if (_searchController.text != filter.query) {
      _searchController.value = TextEditingValue(
        text: filter.query,
        selection: TextSelection.collapsed(offset: filter.query.length),
      );
    }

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
          'Date Journal & History',
          journal.searchAcrossAllDates
              ? 'Searching across all ${journal.entries.length} journal records'
              : fullDateLabel(selectedDate),
          badge: 'Calendar Date Selector',
        ),
        const SizedBox(height: 12),
        DateSelectorBar(
          selectedDate: selectedDate,
          entries: journal.entries,
          onDateSelected: (date) {
            journal.selectDate(date);
            if (journal.searchAcrossAllDates) {
              journal.toggleSearchScope(false);
            }
          },
        ),
        if (!journal.searchAcrossAllDates)
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Journal for ${dateLabel(context, selectedDate)}',
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          [
                            '${daySummary.mealCount} meals',
                            '${daySummary.drinkCount} drinks',
                            if (daySummary.totalVolumeMl > 0)
                              '${daySummary.totalVolumeMl} ml',
                            if (daySummary.totalCalories > 0)
                              '${daySummary.totalCalories} kcal',
                            if (daySummary.totalSpend > 0)
                              '$currency${daySummary.totalSpend.toStringAsFixed(2)}',
                          ].join(' · '),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              EntryEditorScreen(initialDay: selectedDate),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add, size: 17),
                    label: const Text('Add here'),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        TextField(
          controller: _searchController,
          onChanged: (value) =>
              journal.updateFilter(filter.copyWith(query: value)),
          decoration: InputDecoration(
            hintText: 'Search name, tag, venue or tasting notes…',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: filter.query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    onPressed: () {
                      _searchController.clear();
                      journal.updateFilter(filter.copyWith(query: ''));
                    },
                    icon: const Icon(Icons.close),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FilterChip(
                label: const Text('All Dates'),
                avatar: const Icon(Icons.public, size: 16),
                selected: journal.searchAcrossAllDates,
                onSelected: journal.toggleSearchScope,
              ),
              const SizedBox(width: 6),
              FilterChip(
                label: const Text('Meals'),
                selected: filter.kind == EntryKind.meal,
                onSelected: (selected) => journal.updateFilter(
                  selected
                      ? filter.copyWith(kind: EntryKind.meal)
                      : filter.copyWith(clearKind: true),
                ),
              ),
              const SizedBox(width: 6),
              FilterChip(
                label: const Text('Drinks'),
                selected: filter.kind == EntryKind.drink,
                onSelected: (selected) => journal.updateFilter(
                  selected
                      ? filter.copyWith(kind: EntryKind.drink)
                      : filter.copyWith(clearKind: true),
                ),
              ),
              const SizedBox(width: 6),
              FilterChip(
                label: const Text('Favourites'),
                selected: filter.favoritesOnly,
                onSelected: (selected) => journal.updateFilter(
                  filter.copyWith(favoritesOnly: selected),
                ),
              ),
              const SizedBox(width: 6),
              FilterChip(
                label: const Text('4★ & above'),
                selected: filter.minRating == 4,
                onSelected: (selected) => journal.updateFilter(
                  filter.copyWith(minRating: selected ? 4 : 0),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            if (tags.isNotEmpty)
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: ValueKey('tag_${filter.tag}'),
                  initialValue: tags.contains(filter.tag) ? filter.tag : '',
                  decoration: const InputDecoration(
                    labelText: 'Filter by tag',
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('All tags')),
                    ...tags.map(
                      (value) =>
                          DropdownMenuItem(value: value, child: Text(value)),
                    ),
                  ],
                  onChanged: (value) => journal.updateFilter(
                    filter.copyWith(tag: value ?? ''),
                  ),
                ),
              ),
            if (tags.isNotEmpty) const SizedBox(width: 8),
            Expanded(
              child: DropdownButtonFormField<EntrySortOrder>(
                key: ValueKey('sort_${filter.sort.name}'),
                initialValue: filter.sort,
                decoration: const InputDecoration(
                  labelText: 'Sort order',
                  isDense: true,
                ),
                items: EntrySortOrder.values
                    .map(
                      (order) => DropdownMenuItem(
                        value: order,
                        child: Text(order.label),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    journal.updateFilter(filter.copyWith(sort: value));
                  }
                },
              ),
            ),
          ],
        ),
        if (filter.isActive || journal.searchAcrossAllDates)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () {
                _searchController.clear();
                journal.resetFilters();
              },
              icon: const Icon(Icons.restart_alt, size: 17),
              label: const Text('Reset filters'),
            ),
          ),
        const SizedBox(height: 6),
        if (visibleEntries.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(Icons.event_note_outlined, size: 36),
                  const SizedBox(height: 8),
                  Text(
                    journal.searchAcrossAllDates
                        ? 'No entries match your search filters.'
                        : 'No entries logged on ${dateLabel(context, selectedDate)}.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Use Select Date above to pick another day, or add an entry for this date.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          )
        else
          ...visibleEntries.map(
            (entry) => EntryCard(
              entry: entry,
              currency: currency,
              showDate: journal.searchAcrossAllDates,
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
      ],
    );
  }
}
