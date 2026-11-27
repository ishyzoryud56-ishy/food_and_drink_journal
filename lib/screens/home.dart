import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/entry.dart';
import '../state/journal.dart';
import '../widgets/diary.dart';
import 'detail.dart';
import 'editor.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeState();
}

class _HomeState extends State<HomeScreen> with WidgetsBindingObserver {
  int tab = 0;
  DateTime day = dayOf(DateTime.now());
  DateTime week = mondayOf(DateTime.now());
  String tag = '';
  bool signingOut = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() {});
    }
  }

  Future<void> signOut() async {
    if (signingOut) return;

    final journal = context.read<Journal>();
    final messenger = ScaffoldMessenger.of(context);

    if (journal.pending || journal.writes > 0) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Reconnect and let pending changes sync before signing out.',
          ),
        ),
      );
      return;
    }

    setState(() => signingOut = true);

    try {
      await FirebaseAuth.instance.signOut();

      if (messenger.mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('You have signed out.')),
        );
      }
    } catch (e) {
      if (messenger.mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(explainError(e))),
        );
      }
    } finally {
      if (mounted) {
        setState(() => signingOut = false);
      }
    }
  }

  void openHistory(DateTime date) {
    setState(() {
      day = dayOf(date);
      tag = '';
      tab = 1;
    });
  }

  void openEditor() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => EntryEditor(initialDay: tab == 1 ? day : null),
      ),
    );
  }

  List<Widget> entryTiles(List<Entry> entries, String emptyMessage) {
    if (entries.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 28),
          child: Text(emptyMessage),
        ),
      ];
    }

    return entries.map((entry) {
      return EntryTile(
        entry,
        () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => DetailScreen(entry.id),
          ),
        ),
      );
    }).toList();
  }

  Widget weekControls(DateTime date, ValueChanged<int> move) {
    return Row(
      children: [
        IconButton(
          tooltip: 'Previous week',
          onPressed: () => move(-7),
          icon: const Icon(Icons.chevron_left),
        ),
        Expanded(
          child: Center(
            child: Text('Week of ${dateLabel(context, mondayOf(date))}'),
          ),
        ),
        IconButton(
          tooltip: 'Next week',
          onPressed: () => move(7),
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }

  List<Widget> history(Journal journal) {
    final tags = journal.entries
        .map((entry) => entry.tag)
        .where((value) => value.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    final activeTag = tags.contains(tag) ? tag : '';

    return [
      DiaryCover('Journal history', dateLabel(context, day)),
      weekControls(day, (days) {
        setState(() => day = offsetDay(day, days));
      }),
      WeekStrip(
        day: day,
        entries: journal.entries,
        onDay: (date) => setState(() => day = date),
      ),
      const SizedBox(height: 12),
      if (tags.isNotEmpty)
        DropdownButtonFormField<String>(
          key: ValueKey(activeTag),
          initialValue: activeTag,
          decoration: const InputDecoration(labelText: 'Filter by tag'),
          items: [
            const DropdownMenuItem(value: '', child: Text('All tags')),
            ...tags.map(
              (value) => DropdownMenuItem(
                value: value,
                child: Text(value),
              ),
            ),
          ],
          onChanged: (value) => setState(() => tag = value ?? ''),
        ),
      ...entryTiles(
        entriesForDay(journal.entries, day, activeTag),
        'No entries for this date and filter.',
      ),
    ];
  }

  List<Widget> summary(Journal journal) {
    final entries = entriesForWeek(journal.entries, week);
    final meals = entries.where((entry) => entry.kind == EntryKind.meal).length;
    final drinks = entries.length - meals;

    final counts = List.generate(
      7,
      (index) => entriesForDay(entries, offsetDay(week, index)).length,
    );

    final largestCount = counts.fold<int>(
      1,
      (largest, count) => count > largest ? count : largest,
    );

    return [
      DiaryCover('Weekly summary', '$meals meals  ·  $drinks drinks'),
      weekControls(week, (days) {
        setState(() => week = offsetDay(week, days));
      }),
      ...List.generate(7, (index) {
        final date = offsetDay(week, index);

        return Card(
          child: ListTile(
            onTap: () => openHistory(date),
            title: Text('${weekdays[index]} · ${dateLabel(context, date)}'),
            subtitle: LinearProgressIndicator(
              value: counts[index] / largestCount,
              color: rust,
              backgroundColor: mint,
            ),
            trailing: Text(
              '${counts[index]}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        );
      }),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<Journal>();
    final today = DateTime.now();
    final todayEntries = entriesForDay(journal.entries, today);
    final hasPendingChanges = journal.pending || journal.writes > 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Food & Drink Journal',
          style: TextStyle(fontFamily: 'serif'),
        ),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: signingOut ? null : signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            if (journal.loading) const LinearProgressIndicator(),
            if (journal.readError != null)
              ListTile(
                title: Text(journal.readError!),
                trailing: TextButton(
                  onPressed: journal.listen,
                  child: const Text('Retry'),
                ),
              ),
            if (journal.cached || hasPendingChanges)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  hasPendingChanges
                      ? 'Pending sync · changes saved on this device'
                      : 'Showing the local journal cache',
                ),
              ),
            if (tab == 0) ...[
              DiaryCover('Today’s journal', dateLabel(context, today)),
              const SizedBox(height: 18),
              Text(
                'Today’s entries (${todayEntries.length})',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              ...entryTiles(
                todayEntries,
                'Your page is empty. Add your first meal or drink below.',
              ),
            ] else if (tab == 1) ...[
              ...history(journal),
            ] else ...[
              ...summary(journal),
            ],
          ],
        ),
      ),
      floatingActionButton: tab == 2
          ? null
          : FloatingActionButton.extended(
              onPressed: openEditor,
              icon: const Icon(Icons.add),
              label: const Text('Add entry'),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (index) => setState(() => tab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.wb_sunny_outlined),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart),
            label: 'Summary',
          ),
        ],
      ),
    );
  }
}
