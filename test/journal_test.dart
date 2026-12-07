import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_and_drink_journal/models/daily_goals.dart';
import 'package:food_and_drink_journal/models/discovered_item.dart';
import 'package:food_and_drink_journal/models/entry.dart';
import 'package:food_and_drink_journal/repositories/journal_repository.dart';
import 'package:food_and_drink_journal/screens/editor_screen.dart';
import 'package:food_and_drink_journal/screens/shell_screen.dart';
import 'package:food_and_drink_journal/services/food_discovery_api.dart';
import 'package:food_and_drink_journal/theme/app_theme.dart';
import 'package:food_and_drink_journal/viewmodels/discovery_viewmodel.dart';
import 'package:food_and_drink_journal/viewmodels/journal_viewmodel.dart';
import 'package:food_and_drink_journal/viewmodels/theme_viewmodel.dart';
import 'package:food_and_drink_journal/widgets/custom_charts.dart';
import 'package:food_and_drink_journal/widgets/date_selector_bar.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

class FakeJournalDataSource implements JournalDataSource {
  final _entriesCtrl = StreamController<JournalSnapshot>.broadcast();
  final _presetsCtrl = StreamController<List<QuickPreset>>.broadcast();
  final _goalsCtrl = StreamController<DailyGoals>.broadcast();
  final _bookmarksCtrl = StreamController<List<DiscoveredItem>>.broadcast();

  final List<Entry> store = [];
  final List<QuickPreset> presetStore = [];
  final List<DiscoveredItem> bookmarkStore = [];
  DailyGoals currentGoals = const DailyGoals();
  int _seq = 1;

  void emitAll({bool cached = false, bool pending = false}) {
    final sorted = [...store]..sort((a, b) => b.at.compareTo(a.at));
    _entriesCtrl.add(
      JournalSnapshot(
        entries: sorted,
        cached: cached,
        pending: pending,
        pendingCount: pending ? 1 : 0,
      ),
    );
    _presetsCtrl.add([...presetStore]);
    _goalsCtrl.add(currentGoals);
    _bookmarksCtrl.add([...bookmarkStore]);
  }

  @override
  Stream<JournalSnapshot> watchEntries() => _entriesCtrl.stream;

  @override
  Stream<List<QuickPreset>> watchPresets() => _presetsCtrl.stream;

  @override
  Stream<DailyGoals> watchGoals() => _goalsCtrl.stream;

  @override
  Stream<List<DiscoveredItem>> watchBookmarks() => _bookmarksCtrl.stream;

  @override
  String newEntryId() => 'entry_${_seq++}';

  @override
  String newPresetId() => 'preset_${_seq++}';

  @override
  Future<void> saveEntry(Entry entry, {Entry? original}) async {
    store.removeWhere((e) => e.id == entry.id);
    store.add(entry);
    emitAll();
  }

  @override
  Future<void> deleteEntry(String id) async {
    store.removeWhere((e) => e.id == id);
    emitAll();
  }

  @override
  Future<void> savePreset(QuickPreset preset) async {
    presetStore.removeWhere((p) => p.id == preset.id);
    presetStore.add(preset);
    emitAll();
  }

  @override
  Future<void> deletePreset(String id) async {
    presetStore.removeWhere((p) => p.id == id);
    emitAll();
  }

  @override
  Future<void> saveGoals(DailyGoals goals) async {
    currentGoals = goals;
    emitAll();
  }

  @override
  Future<void> saveBookmark(DiscoveredItem item) async {
    bookmarkStore.removeWhere((b) => b.id == item.id);
    bookmarkStore.add(item);
    emitAll();
  }

  @override
  Future<void> deleteBookmark(String id) async {
    bookmarkStore.removeWhere((b) => b.id == id);
    emitAll();
  }
}

void main() {
  final monday = DateTime(2026, 11, 23);

  Entry meal(
    int offset, {
    String name = 'Rice',
    String tag = 'Homemade',
    int rating = 4,
    int calories = 450,
    bool fav = false,
  }) =>
      Entry(
        id: '$offset-$name-$tag',
        name: name,
        kind: EntryKind.meal,
        at: offsetDay(monday, offset),
        occasion: 'Lunch',
        tag: tag,
        rating: rating,
        calories: calories,
        isFavorite: fav,
      );

  final sample = [
    meal(-1),
    meal(0, name: 'Spiced Curry', rating: 5, calories: 620, fav: true),
    meal(0, name: 'Campus Wrap', tag: 'Campus', rating: 3, calories: 380),
    meal(6),
    meal(7),
  ];

  group('Calendar and date boundaries', () {
    test('Monday starts its own week', () {
      expect(mondayOf(monday), monday);
    });

    test('Sunday belongs to preceding Monday', () {
      expect(mondayOf(offsetDay(monday, 6)), monday);
    });

    test('Week spans a year boundary', () {
      expect(mondayOf(DateTime(2027, 1, 1)), DateTime(2026, 12, 28));
    });

    test('Both week boundaries are respected', () {
      expect(entriesForWeek(sample, monday).length, 3);
    });

    test('Filters by local calendar day and ignores tag case', () {
      expect(entriesForDay(sample, monday).length, 2);
      expect(entriesForDay(sample, monday, 'campus').length, 1);
      expect(entriesForDay(sample, offsetDay(monday, 4)), isEmpty);
    });

    test('Month calendar grid aligns to full Monday-to-Sunday weeks', () {
      final grid = daysInMonthGrid(DateTime(2026, 12, 1));
      expect(grid.length % 7, 0);
      expect(grid.first.weekday, DateTime.monday);
      expect(grid.any((d) => d == DateTime(2026, 12, 1)), isTrue);
      expect(grid.any((d) => d == DateTime(2026, 12, 31)), isTrue);
    });
  });

  group('Sensory flavour profile, filtering and hydration analytics', () {
    test('FlavourProfile serialises, clamps bounds and identifies dominant notes', () {
      final profile = FlavourProfile.fromMap({
        'sweet': 2,
        'savoury': 5,
        'spicy': 5,
        'rich': 9,
        'refreshing': -3,
      });
      expect(profile.rich, 5);
      expect(profile.refreshing, 0);
      expect(profile.dominantLabel, 'Savoury & Spicy');
      expect(FlavourProfile.fromMap(profile.toMap()), profile);
    });

    test('EntryFilter searches text, filters favourites/ratings and sorts', () {
      const favFilter = EntryFilter(
        favoritesOnly: true,
        minRating: 4,
        query: 'curry',
      );
      final matched = favFilter.apply(sample);
      expect(matched.length, 1);
      expect(matched.first.name, 'Spiced Curry');

      const calSort = EntryFilter(sort: EntrySortOrder.highestCalories);
      final ordered = calSort.apply(entriesForDay(sample, monday));
      expect(ordered.first.calories, 620);
      expect(ordered.last.calories, 380);
    });

    test('DaySummary and hydration streak compute daily metrics accurately', () {
      final today = DateTime(2026, 12, 7);
      final hydrationEntries = [
        Entry(
          id: 'w1',
          name: 'Water',
          kind: EntryKind.drink,
          at: today,
          occasion: 'Other',
          volumeMl: 2200,
        ),
        Entry(
          id: 'w2',
          name: 'Water',
          kind: EntryKind.drink,
          at: offsetDay(today, -1),
          occasion: 'Other',
          volumeMl: 2400,
        ),
      ];
      expect(calculateHydrationStreak(hydrationEntries, 2000, today), 2);
      final sum = DaySummary.fromEntries(entriesForDay(sample, monday));
      expect(sum.mealCount, 2);
      expect(sum.totalCalories, 1000);
      expect(sum.averageRating, 4.0);
    });
  });

  group('REST API client and offline disk cache fallback', () {
    test('Parses TheMealDB response and falls back to disk cache when offline', () async {
      final tempFile = File(
        '${Directory.systemTemp.path}/fdj_test_cache_${DateTime.now().microsecondsSinceEpoch}.json',
      );
      addTearDown(() async {
        if (await tempFile.exists()) await tempFile.delete();
      });

      final onlineClient = MockClient((request) async {
        expect(request.url.host, 'www.themealdb.com');
        return http.Response(
          jsonEncode({
            'meals': [
              {
                'idMeal': '52772',
                'strMeal': 'Teriyaki Chicken Casserole',
                'strCategory': 'Chicken',
                'strArea': 'Japanese',
                'strInstructions': 'Bake until tender.',
                'strIngredient1': 'Chicken',
                'strMeasure1': '400g',
              },
            ],
          }),
          200,
        );
      });

      final onlineService = FoodDiscoveryApiService(
        client: onlineClient,
        cacheFile: tempFile,
      );
      final liveResult = await onlineService.search(
        kind: EntryKind.meal,
        query: 'teriyaki',
      );
      expect(liveResult.fromCache, isFalse);
      expect(liveResult.items.single.name, 'Teriyaki Chicken Casserole');
      expect(liveResult.items.single.ingredients.first, '400g Chicken');

      // Allow asynchronous disk persistence to flush.
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final offlineClient = MockClient((_) async {
        throw const SocketException('Network unreachable');
      });
      final offlineService = FoodDiscoveryApiService(
        client: offlineClient,
        cacheFile: tempFile,
      );
      final cachedResult = await offlineService.search(
        kind: EntryKind.meal,
        query: 'teriyaki',
      );
      expect(cachedResult.fromCache, isTrue);
      expect(cachedResult.notice, contains('No internet connection'));
      expect(cachedResult.items.single.name, 'Teriyaki Chicken Casserole');
    });
  });

  group('JournalViewModel CRUD, Date Selector state and Undo Delete', () {
    test('Supports quick water log, date selection, and delete with undo', () async {
      final fakeRepo = FakeJournalDataSource();
      VoidCallback? capturedUndo;
      final vm = JournalViewModel(
        fakeRepo,
        (_, {onUndo}) => capturedUndo = onUndo,
      );
      fakeRepo.emitAll();
      await Future<void>.delayed(Duration.zero);

      await vm.quickAddWater(ml: 300, forDate: monday);
      expect(vm.entries.length, 1);
      expect(vm.entries.first.volumeMl, 300);

      vm.selectDate(monday);
      expect(vm.filteredHistoryEntries.length, 1);

      vm.selectDate(offsetDay(monday, 2));
      expect(vm.filteredHistoryEntries, isEmpty);

      final created = vm.entries.first;
      await vm.deleteEntryWithUndo(created);
      expect(vm.entries, isEmpty);
      expect(capturedUndo, isNotNull);

      capturedUndo!();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(vm.entries.length, 1);
      expect(vm.entries.first.name, 'Fresh Water (300 ml)');
      vm.dispose();
    });
  });

  group('Custom UI widgets, DateSelectorBar and Screen validation', () {
    testWidgets('WeekStrip returns tapped calendar date', (tester) async {
      DateTime? selected;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: WeekStrip(
              day: monday,
              entries: sample,
              onDay: (d) => selected = d,
            ),
          ),
        ),
      );
      await tester.tap(find.text('26'));
      expect(selected, DateTime(2026, 11, 26));
    });

    testWidgets('DateSelectorBar toggles Week/Month calendar and resets to Today',
        (tester) async {
      DateTime current = DateTime(2026, 11, 23);
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            return MaterialApp(
              theme: AppTheme.light(),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: DateSelectorBar(
                    selectedDate: current,
                    entries: sample,
                    onDateSelected: (next) => setState(() => current = next),
                  ),
                ),
              ),
            );
          },
        ),
      );

      expect(find.byKey(const Key('select_date_picker_btn')), findsOneWidget);
      expect(find.byKey(const Key('jump_today_chip')), findsOneWidget);

      // Expand to full Month Calendar Grid.
      await tester.tap(find.byKey(const Key('toggle_calendar_mode_btn')));
      await tester.pumpAndSettle();
      expect(find.text('November 2026'), findsOneWidget);

      // Tap Today quick-reset chip.
      await tester.tap(find.byKey(const Key('jump_today_chip')));
      await tester.pumpAndSettle();
      expect(current, dayOf(DateTime.now()));
    });

    testWidgets('Custom painters render FlavourRadarChart and HydrationGaugeRing',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: Column(
              children: [
                FlavourRadarChart(
                  profile: FlavourProfile(sweet: 3, savoury: 4, spicy: 2),
                ),
                HydrationGaugeRing(
                  currentMl: 1100,
                  targetMl: 2200,
                  currentCalories: 900,
                  targetCalories: 2000,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('1100 ml'), findsOneWidget);
    });

    testWidgets('EntryEditorScreen switches Drink label and validates input',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const EntryEditorScreen(),
        ),
      );
      await tester.tap(find.text('Drink'));
      await tester.pumpAndSettle();
      expect(find.text('Drink name'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Calories (kcal)'),
        '99999',
      );
      await tester.ensureVisible(find.text('Save entry'));
      await tester.tap(find.text('Save entry'));
      await tester.pumpAndSettle();

      expect(find.text('Enter a name for this entry.'), findsOneWidget);
      expect(find.text('Enter 0–10000 for calories.'), findsOneWidget);
    });

    testWidgets('ShellScreen navigates across Today, Date Journal, Insights and Goals',
        (tester) async {
      final fakeRepo = FakeJournalDataSource();
      final journalVm = JournalViewModel(fakeRepo, (_, {onUndo}) {});
      final tempThemeFile = File(
        '${Directory.systemTemp.path}/fdj_theme_test_${DateTime.now().microsecondsSinceEpoch}.txt',
      );
      addTearDown(() async {
        journalVm.dispose();
        if (await tempThemeFile.exists()) await tempThemeFile.delete();
      });

      final discoveryApi = FoodDiscoveryApiService(
        client: MockClient(
          (_) async => http.Response(jsonEncode({'meals': []}), 200),
        ),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => ThemeViewModel(storageFile: tempThemeFile),
            ),
            ChangeNotifierProvider(
              create: (_) => DiscoveryViewModel(api: discoveryApi),
            ),
            ChangeNotifierProvider.value(value: journalVm),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const ShellScreen(),
          ),
        ),
      );
      fakeRepo.emitAll();
      await tester.pumpAndSettle();

      expect(find.text('Today’s Journal'), findsOneWidget);

      await tester.tap(find.text('Journal'));
      await tester.pumpAndSettle();
      expect(find.text('Date Journal & History'), findsOneWidget);
      expect(find.byKey(const Key('select_date_picker_btn')), findsOneWidget);

      await tester.tap(find.text('Insights'));
      await tester.pumpAndSettle();
      expect(find.text('Weekly Insights'), findsOneWidget);

      await tester.tap(find.text('Goals'));
      await tester.pumpAndSettle();
      expect(find.text('Goals, Presets & Sync'), findsOneWidget);
    });
  });
}
