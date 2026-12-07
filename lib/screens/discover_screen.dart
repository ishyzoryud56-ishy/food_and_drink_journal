import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/discovered_item.dart';
import '../models/entry.dart';
import '../theme/app_theme.dart';
import '../viewmodels/discovery_viewmodel.dart';
import '../viewmodels/journal_viewmodel.dart';
import '../widgets/diary_header.dart';
import 'editor_screen.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _search = TextEditingController();
  bool _showSavedTab = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<DiscoveryViewModel>().ensureLoaded();
      }
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _showItemDetails(BuildContext context, DiscoveredItem item) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.68,
          maxChildSize: 0.9,
          minChildSize: 0.4,
          builder: (_, scrollController) {
            return ListView(
              controller: scrollController,
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  item.name,
                  style: Theme.of(sheetContext).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${item.kind.label} · ${item.category} · ${item.originOrGlass} (${item.sourceApi})',
                  style: Theme.of(sheetContext).textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                if (item.ingredients.isNotEmpty) ...[
                  Text(
                    'Ingredients',
                    style: Theme.of(sheetContext).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: item.ingredients
                        .map((ing) => Chip(label: Text(ing)))
                        .toList(),
                  ),
                  const SizedBox(height: 14),
                ],
                if (item.instructions.isNotEmpty) ...[
                  Text(
                    'Preparation Notes',
                    style: Theme.of(sheetContext).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(item.instructions),
                  const SizedBox(height: 18),
                ],
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            EntryEditorScreen(prefillDiscovery: item),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add_task),
                  label: const Text('Log This to My Journal'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final discovery = context.watch<DiscoveryViewModel>();
    final journal = context.watch<JournalViewModel>();
    final suggestions = discovery.selectedKind == EntryKind.meal
        ? const ['Chicken', 'Pasta', 'Salad', 'Curry', 'Salmon']
        : const ['Tea', 'Coffee', 'Lemon', 'Mint', 'Smoothie'];

    final displayedItems =
        _showSavedTab ? journal.bookmarks : discovery.results;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        DiaryCover(
          'Discover Meals & Drinks',
          'Live HTTP REST API lookup with offline disk cache & saved bookmarks.',
          badge: _showSavedTab
              ? 'Offline Bookmarks (${journal.bookmarks.length})'
              : discovery.selectedKind == EntryKind.meal
                  ? 'TheMealDB REST API'
                  : 'TheCocktailDB REST API',
        ),
        const SizedBox(height: 12),
        SegmentedButton<int>(
          segments: [
            const ButtonSegment(
              value: 0,
              label: Text('Meals API'),
              icon: Icon(Icons.restaurant),
            ),
            const ButtonSegment(
              value: 1,
              label: Text('Drinks API'),
              icon: Icon(Icons.local_cafe_outlined),
            ),
            ButtonSegment(
              value: 2,
              label: Text('Saved (${journal.bookmarks.length})'),
              icon: const Icon(Icons.bookmark_outline),
            ),
          ],
          selected: {
            _showSavedTab
                ? 2
                : (discovery.selectedKind == EntryKind.meal ? 0 : 1),
          },
          onSelectionChanged: (selection) {
            final idx = selection.first;
            if (idx == 2) {
              setState(() => _showSavedTab = true);
            } else {
              setState(() => _showSavedTab = false);
              discovery.setKind(idx == 0 ? EntryKind.meal : EntryKind.drink);
            }
          },
        ),
        if (!_showSavedTab) ...[
          const SizedBox(height: 12),
          TextField(
            controller: _search,
            onSubmitted: (val) => discovery.search(val),
            decoration: InputDecoration(
              hintText:
                  'Search ${discovery.selectedKind == EntryKind.meal ? "meals & recipes" : "drinks & beverages"}…',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                tooltip: 'Search REST API',
                onPressed: () => discovery.search(_search.text),
                icon: const Icon(Icons.arrow_forward),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: suggestions.map((term) {
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ActionChip(
                    label: Text(term),
                    onPressed: () {
                      _search.text = term;
                      discovery.search(term);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          if (discovery.notice != null)
            Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.softHydration,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.offline_pin_outlined,
                    size: 18,
                    color: AppColors.hydration,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      discovery.notice!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.hydration,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => discovery.search(_search.text),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
        ],
        const SizedBox(height: 12),
        if (!_showSavedTab && discovery.loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 36),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (displayedItems.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                _showSavedTab
                    ? 'No offline bookmarks yet. Tap the bookmark icon on any discovered meal or drink to keep it offline.'
                    : 'No items matched "${_search.text}". Try another keyword.',
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          ...displayedItems.map((item) {
            final saved = journal.isBookmarked(item.id);
            return Card(
              child: ListTile(
                onTap: () => _showItemDetails(context, item),
                leading: CircleAvatar(
                  backgroundColor: item.kind == EntryKind.meal
                      ? AppColors.softRust
                      : AppColors.softHydration,
                  child: Icon(
                    item.kind.icon,
                    color: item.kind == EntryKind.meal
                        ? AppColors.rust
                        : AppColors.hydration,
                  ),
                ),
                title: Text(
                  item.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  [
                    item.category,
                    item.originOrGlass,
                    if (item.suggestedCalories > 0)
                      '~${item.suggestedCalories} kcal',
                    if (item.suggestedVolumeMl > 0)
                      '${item.suggestedVolumeMl} ml',
                  ].join(' · '),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: saved
                          ? 'Remove offline bookmark'
                          : 'Bookmark for offline access',
                      onPressed: () => journal.toggleBookmark(item),
                      icon: Icon(
                        saved ? Icons.bookmark : Icons.bookmark_border,
                        color: saved ? AppColors.rust : null,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Log to journal',
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                EntryEditorScreen(prefillDiscovery: item),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}
