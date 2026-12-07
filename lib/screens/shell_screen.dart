import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/entry.dart';
import '../viewmodels/journal_viewmodel.dart';
import '../viewmodels/theme_viewmodel.dart';
import 'analytics_screen.dart';
import 'discover_screen.dart';
import 'editor_screen.dart';
import 'goals_presets_screen.dart';
import 'history_screen.dart';
import 'today_screen.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> with WidgetsBindingObserver {
  int _tab = 0;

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
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {});
    }
  }

  void _openDateInHistory(DateTime date) {
    final journal = context.read<JournalViewModel>();
    journal.selectDate(date);
    if (journal.searchAcrossAllDates) {
      journal.toggleSearchScope(false);
    }
    setState(() => _tab = 1);
  }

  Future<void> _quickPickDateFromAppBar() async {
    final journal = context.read<JournalViewModel>();
    final picked = await showDatePicker(
      context: context,
      initialDate: journal.selectedDate,
      firstDate: DateTime(2000, 1, 1),
      lastDate: DateTime(2100, 12, 31),
      helpText: 'Select date to view journal',
      confirmText: 'View date',
    );
    if (picked != null && mounted) {
      _openDateInHistory(dayOf(picked));
    }
  }

  void _openEditor() {
    final journal = context.read<JournalViewModel>();
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => EntryEditorScreen(
          initialDay: _tab == 1 ? journal.selectedDate : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeVm = context.watch<ThemeViewModel>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final pages = <Widget>[
      TodayScreen(
        onJumpToDateJournal: _openDateInHistory,
        onOpenGoalsTab: () => setState(() => _tab = 4),
      ),
      const HistoryScreen(),
      AnalyticsScreen(onInspectDate: _openDateInHistory),
      const DiscoverScreen(),
      const GoalsPresetsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Food & Drink Journal',
          style: TextStyle(fontFamily: 'serif', fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Select date journal',
            onPressed: _quickPickDateFromAppBar,
            icon: const Icon(Icons.calendar_month_outlined),
          ),
          IconButton(
            tooltip: isDark ? 'Light theme' : 'Dark theme',
            onPressed: () => themeVm.setMode(
              isDark ? ThemeMode.light : ThemeMode.dark,
            ),
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
          ),
        ],
      ),
      body: SafeArea(child: pages[_tab]),
      floatingActionButton: (_tab == 0 || _tab == 1)
          ? FloatingActionButton.extended(
              onPressed: _openEditor,
              icon: const Icon(Icons.add),
              label: const Text('Add entry'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.wb_sunny_outlined),
            selectedIcon: Icon(Icons.wb_sunny),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Journal',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Insights',
          ),
          NavigationDestination(
            icon: Icon(Icons.travel_explore_outlined),
            selectedIcon: Icon(Icons.travel_explore),
            label: 'Discover',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_outlined),
            selectedIcon: Icon(Icons.tune),
            label: 'Goals',
          ),
        ],
      ),
    );
  }
}
