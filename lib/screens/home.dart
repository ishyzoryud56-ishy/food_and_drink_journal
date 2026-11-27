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
  DateTime day = dayOf(DateTime.now()), week = mondayOf(DateTime.now());
  String tag = '';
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
    if (state == AppLifecycleState.resumed) setState(() {});
  }

  void openHistory(DateTime date) => setState(() {
        day = dayOf(date);
        tag = '';
        tab = 1;
      });
  void edit() => Navigator.push(
      context,
      MaterialPageRoute<void>(
          builder: (_) => EntryEditor(initialDay: tab == 1 ? day : null)));
  List<Widget> tiles(List<Entry> entries, String empty) => entries.isEmpty
      ? [
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Text(empty))
        ]
      : entries
          .map((e) => EntryTile(
              e,
              () => Navigator.push(context,
                  MaterialPageRoute<void>(builder: (_) => DetailScreen(e.id)))))
          .toList();
  Widget weekControls(DateTime date, ValueChanged<int> move) => Row(children: [
        IconButton(
            tooltip: 'Previous week',
            onPressed: () => move(-7),
            icon: const Icon(Icons.chevron_left)),
        Expanded(
            child: Center(
                child: Text('Week of ${dateLabel(context, mondayOf(date))}'))),
        IconButton(
            tooltip: 'Next week',
            onPressed: () => move(7),
            icon: const Icon(Icons.chevron_right))
      ]);

  List<Widget> history(Journal j) {
    final tags = j.entries
        .map((e) => e.tag)
        .where((t) => t.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    final active = tags.contains(tag) ? tag : '';
    return [
      DiaryCover('Journal history', dateLabel(context, day)),
      weekControls(day, (n) => setState(() => day = offsetDay(day, n))),
      WeekStrip(
          day: day, entries: j.entries, onDay: (d) => setState(() => day = d)),
      const SizedBox(height: 12),
      if (tags.isNotEmpty)
        DropdownButtonFormField<String>(
            key: ValueKey(active),
            initialValue: active,
            decoration: const InputDecoration(labelText: 'Filter by tag'),
            items: [
              const DropdownMenuItem(value: '', child: Text('All tags')),
              ...tags.map((t) => DropdownMenuItem(value: t, child: Text(t)))
            ],
            onChanged: (v) => setState(() => tag = v ?? '')),
      ...tiles(entriesForDay(j.entries, day, active),
          'No entries for this date and filter.')
    ];
  }

  List<Widget> summary(Journal j) {
    final entries = entriesForWeek(j.entries, week);
    final meals = entries.where((e) => e.kind == EntryKind.meal).length;
    final counts = List.generate(
        7, (i) => entriesForDay(entries, offsetDay(week, i)).length);
    final max = counts.fold<int>(1, (m, n) => n > m ? n : m);
    return [
      DiaryCover('Weekly summary',
          '$meals meals  ·  ${entries.length - meals} drinks'),
      weekControls(week, (n) => setState(() => week = offsetDay(week, n))),
      ...List.generate(
          7,
          (i) => Card(
              child: ListTile(
                  onTap: () => openHistory(offsetDay(week, i)),
                  title: Text(
                      '${weekdays[i]} · ${dateLabel(context, offsetDay(week, i))}'),
                  subtitle: LinearProgressIndicator(
                      value: counts[i] / max,
                      color: rust,
                      backgroundColor: mint),
                  trailing: Text('${counts[i]}',
                      style: Theme.of(context).textTheme.titleLarge))))
    ];
  }

  @override
  Widget build(BuildContext context) {
    final j = context.watch<Journal>();
    final today = DateTime.now(), items = entriesForDay(j.entries, today);
    return Scaffold(
        appBar: AppBar(
            title: const Text('Food & Drink Journal',
                style: TextStyle(fontFamily: 'serif')),
            actions: [
              IconButton(
                  tooltip: 'Sign out',
                  onPressed: () async {
                    if (j.pending || j.writes > 0) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text(
                              'Reconnect and let pending changes sync before signing out.')));
                      return;
                    }
                    try {
                      await FirebaseAuth.instance.signOut();
                    } catch (e) {
                      if (context.mounted)
                        ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(explainError(e))));
                    }
                  },
                  icon: const Icon(Icons.logout))
            ]),
        body: SafeArea(
            child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: [
              if (j.loading) const LinearProgressIndicator(),
              if (j.readError != null)
                ListTile(
                    title: Text(j.readError!),
                    trailing: TextButton(
                        onPressed: j.listen, child: const Text('Retry'))),
              if (j.cached || j.pending || j.writes > 0)
                Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(j.pending || j.writes > 0
                        ? 'Pending sync · changes saved on this device'
                        : 'Showing the local journal cache')),
              if (tab == 0) ...[
                DiaryCover('Today’s journal', dateLabel(context, today)),
                const SizedBox(height: 18),
                Text('Today’s entries (${items.length})',
                    style: Theme.of(context).textTheme.titleLarge),
                ...tiles(items,
                    'Your page is empty. Add your first meal or drink below.')
              ] else if (tab == 1)
                ...history(j)
              else
                ...summary(j)
            ])),
        floatingActionButton: tab == 2
            ? null
            : FloatingActionButton.extended(
                onPressed: edit,
                icon: const Icon(Icons.add),
                label: const Text('Add entry')),
        bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.wb_sunny_outlined), label: 'Today'),
              NavigationDestination(
                  icon: Icon(Icons.menu_book_outlined), label: 'History'),
              NavigationDestination(
                  icon: Icon(Icons.bar_chart), label: 'Summary')
            ]));
  }
}
