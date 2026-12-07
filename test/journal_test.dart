import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_and_drink_journal/models/daily_goals.dart';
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

class FakeJournalRepository implements JournalRepository {
  final _entriesCtrl = StreamController<JournalSnapshot>.broadcast();
  final _presetsCtrl = StreamController<List<QuickPreset>>.broadcast();
  final _goalsCtrl = StreamController<DailyGoals>.broadcast();

  final List<Entry> store = [];
  final List<QuickPreset> presetStore = [];
  DailyGoals currentGoals = const DailyGoals();

  @override
  String get uid => 'test_uid';

  @override
  String? get email => 'student@example.com';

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
  }

  @override
  Future<void> saveUserProfile() async {}

  @override
  Stream<JournalSnapshot> watchEntries() => _entriesCtrl.stream;

  @override
  Stream<List<QuickPreset>> watchPresets() => _presetsCtrl.stream;

  @override
  Stream<DailyGoals> watchGoals() => _goalsCtrl.stream;

  @override
  String createEntryId(String name, DateTime at) => buildReadableId(name, at);

  @override
  String createPresetId(String name, DateTime createdAt) =>
      buildReadableId(name, createdAt);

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

  group('Calendar and readable Firestore IDs', () {
    test('Monday starts its own week and Sunday belongs to preceding Monday',
        () {
      expect(mondayOf(monday), monday);
      expect(mondayOf(offsetDay(monday, 6)), monday);
      expect(mondayOf(DateTime(2027, 1, 1)), DateTime(2026, 12, 28));
    });

    test('Week and day filtering respect calendar boundaries and tag case', () {
      expect(entriesForWeek(sample, monday).length, 3);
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

    test('Generates readable database IDs from user email and item names', () {
      expect(
        resolveUserDocKey(uid: 'abc123', email: 'Student@Example.com'),
        'student@example.com',
      );
      expect(resolveUserDocKey(uid: 'abc123', email: ''), 'abc123');

      final docId = buildReadableId(
        'Chicken Rice & Curry!',
        DateTime(2026, 12, 7, 14, 15, 30, 250),
      );
      expect(docId, 'chicken-rice-curry_2026-12-07_14153025');
    });
  });

  group('Filtering, sorting and hydration analytics', () {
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

    test('DaySummary and hydration streak compute daily metrics accurately',
        () {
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

  group('HTTP REST API service and offline fallback', () {
    test('Parses TheMealDB response and falls back cleanly when offline',
        () async {
      var online = true;
      final client = MockClient((request) async {
        if (!online) {
          throw const SocketException('Network unreachable');
        }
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

      final api = FoodDiscoveryApiService(client: client);
      final liveResult =
          await api.search(kind: EntryKind.meal, query: 'teriyaki');
      expect(liveResult.fromCache, isFalse);
      expect(liveResult.items.single.name, 'Teriyaki Chicken Casserole');

      online = false;
      final offlineResult =
          await api.search(kind: EntryKind.meal, query: 'teriyaki');
      expect(offlineResult.fromCache, isTrue);
      expect(offlineResult.notice, contains('No internet connection'));
      expect(offlineResult.items.single.name, 'Teriyaki Chicken Casserole');
    });
  });

  group('JournalViewModel CRUD, Date Selector state and Undo Delete', () {
    test(
        'Creates readable entry IDs, filters by selected date, and undoes delete',
        () async {
      final fakeRepo = FakeJournalRepository();
      VoidCallback? capturedUndo;
      final vm = JournalViewModel(
        fakeRepo,
        (_, {onUndo}) => capturedUndo = onUndo,
      );
      fakeRepo.emitAll();
      await Future<void>.delayed(Duration.zero);

      await vm.quickAddWater(ml: 250, forDate: monday);
      expect(vm.entries.length, 1);
      expect(vm.entries.first.id, startsWith('water-250-ml_2026-11-23_'));

      vm.selectDate(monday);
      expect(vm.filteredHistoryEntries.length, 1);

      vm.selectDate(offsetDay(monday, 2));
      expect(vm.filteredHistoryEntries, isEmpty);

      final created = vm.entries.first;
      await vm.deleteEntryWithUndo(created);
      expect(vm.entries, isEmpty);

      capturedUndo!();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(vm.entries.length, 1);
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

    testWidgets(
        'DateSelectorBar toggles Week/Month calendar and resets to Today',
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
      await tester.tap(find.byKey(const Key('toggle_calendar_mode_btn')));
      await tester.pumpAndSettle();
      expect(find.text('November 2026'), findsOneWidget);

      await tester.tap(find.byKey(const Key('jump_today_chip')));
      await tester.pumpAndSettle();
      expect(current, dayOf(DateTime.now()));
    });

    testWidgets('HydrationRing renders water percentage and amount',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: HydrationRing(currentMl: 1100, targetMl: 2200),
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

    testWidgets(
        'ShellScreen navigates across Today, Journal, Summary, Ideas and Goals',
        (tester) async {
      final fakeRepo = FakeJournalRepository();
      final journalVm = JournalViewModel(fakeRepo, (_, {onUndo}) {});
      addTearDown(journalVm.dispose);

      final discoveryApi = FoodDiscoveryApiService(
        client: MockClient(
          (_) async => http.Response(jsonEncode({'meals': []}), 200),
        ),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ThemeViewModel()),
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
      expect(find.text('Journal History'), findsOneWidget);

      await tester.tap(find.text('Summary'));
      await tester.pumpAndSettle();
      expect(find.text('Weekly Summary'), findsOneWidget);

      await tester.tap(find.text('Ideas'));
      await tester.pumpAndSettle();
      expect(find.text('Meal & Drink Ideas'), findsOneWidget);

      await tester.tap(find.text('Goals'));
      await tester.pumpAndSettle();
      expect(find.text('Goals & Profile'), findsOneWidget);
    });
  });
}
