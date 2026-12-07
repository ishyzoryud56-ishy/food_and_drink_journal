import 'package:flutter/material.dart';

enum EntryKind { meal, drink }

extension KindLabel on EntryKind {
  String get label => this == EntryKind.meal ? 'Meal' : 'Drink';

  IconData get icon =>
      this == EntryKind.meal ? Icons.restaurant : Icons.local_cafe_outlined;
}

const occasions = ['Breakfast', 'Lunch', 'Dinner', 'Snack', 'Other'];
const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

DateTime dayOf(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime offsetDay(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

DateTime mondayOf(DateTime date) => offsetDay(date, 1 - date.weekday);

DateTime firstOfMonth(DateTime date) => DateTime(date.year, date.month, 1);

/// Builds a readable Firestore document ID from the entered item name and
/// timestamp (for example: `chicken-rice_2026-12-07_14153024`).
String buildReadableId(String name, DateTime timestamp) {
  final slug = name
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  final prefix = slug.isEmpty
      ? 'entry'
      : (slug.length > 28 ? slug.substring(0, 28) : slug);
  final y = timestamp.year.toString().padLeft(4, '0');
  final m = timestamp.month.toString().padLeft(2, '0');
  final d = timestamp.day.toString().padLeft(2, '0');
  final hh = timestamp.hour.toString().padLeft(2, '0');
  final mm = timestamp.minute.toString().padLeft(2, '0');
  final ss = timestamp.second.toString().padLeft(2, '0');
  final cs = (timestamp.millisecond ~/ 10).toString().padLeft(2, '0');
  return '${prefix}_$y-$m-${d}_$hh$mm$ss$cs';
}

/// Builds the full Monday-aligned calendar grid covering [month] (35 or 42 days)
/// for the Month Calendar Date Selector.
List<DateTime> daysInMonthGrid(DateTime month) {
  final first = firstOfMonth(month);
  final gridStart = mondayOf(first);
  final nextMonth = DateTime(month.year, month.month + 1, 1);
  final lastDay = offsetDay(nextMonth, -1);
  final totalDays = lastDay.difference(gridStart).inDays + 1;
  final weeks = (totalDays / 7).ceil();
  return List.generate(weeks * 7, (index) => offsetDay(gridStart, index));
}

class Entry {
  const Entry({
    required this.id,
    required this.name,
    required this.kind,
    required this.at,
    required this.occasion,
    this.tag = '',
    this.notes = '',
    this.rating = 4,
    this.isFavorite = false,
    this.calories = 0,
    this.volumeMl = 0,
    this.pending = false,
  });

  final String id;
  final String name;
  final EntryKind kind;
  final DateTime at;
  final String occasion;
  final String tag;
  final String notes;
  final int rating;
  final bool isFavorite;
  final int calories;
  final int volumeMl;
  final bool pending;

  Entry copyWith({
    String? id,
    String? name,
    EntryKind? kind,
    DateTime? at,
    String? occasion,
    String? tag,
    String? notes,
    int? rating,
    bool? isFavorite,
    int? calories,
    int? volumeMl,
    bool? pending,
  }) {
    return Entry(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      at: at ?? this.at,
      occasion: occasion ?? this.occasion,
      tag: tag ?? this.tag,
      notes: notes ?? this.notes,
      rating: rating ?? this.rating,
      isFavorite: isFavorite ?? this.isFavorite,
      calories: calories ?? this.calories,
      volumeMl: volumeMl ?? this.volumeMl,
      pending: pending ?? this.pending,
    );
  }
}

enum EntrySortOrder {
  newest('Newest first'),
  oldest('Oldest first'),
  highestRated('Highest rated'),
  highestCalories('Highest calories');

  const EntrySortOrder(this.label);
  final String label;
}

class EntryFilter {
  const EntryFilter({
    this.query = '',
    this.kind,
    this.occasion = '',
    this.tag = '',
    this.favoritesOnly = false,
    this.minRating = 0,
    this.sort = EntrySortOrder.newest,
  });

  final String query;
  final EntryKind? kind;
  final String occasion;
  final String tag;
  final bool favoritesOnly;
  final int minRating;
  final EntrySortOrder sort;

  bool get isActive =>
      query.trim().isNotEmpty ||
      kind != null ||
      occasion.isNotEmpty ||
      tag.isNotEmpty ||
      favoritesOnly ||
      minRating > 0 ||
      sort != EntrySortOrder.newest;

  EntryFilter copyWith({
    String? query,
    EntryKind? kind,
    bool clearKind = false,
    String? occasion,
    String? tag,
    bool? favoritesOnly,
    int? minRating,
    EntrySortOrder? sort,
  }) {
    return EntryFilter(
      query: query ?? this.query,
      kind: clearKind ? null : (kind ?? this.kind),
      occasion: occasion ?? this.occasion,
      tag: tag ?? this.tag,
      favoritesOnly: favoritesOnly ?? this.favoritesOnly,
      minRating: minRating ?? this.minRating,
      sort: sort ?? this.sort,
    );
  }

  List<Entry> apply(Iterable<Entry> source) {
    final needle = query.trim().toLowerCase();
    final filtered = source.where((entry) {
      if (kind != null && entry.kind != kind) return false;
      if (occasion.isNotEmpty && entry.occasion != occasion) return false;
      if (tag.isNotEmpty && entry.tag.toLowerCase() != tag.toLowerCase()) {
        return false;
      }
      if (favoritesOnly && !entry.isFavorite) return false;
      if (minRating > 0 && entry.rating < minRating) return false;
      if (needle.isNotEmpty) {
        final haystack =
            '${entry.name} ${entry.tag} ${entry.notes} ${entry.occasion}'
                .toLowerCase();
        if (!haystack.contains(needle)) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      return switch (sort) {
        EntrySortOrder.newest => b.at.compareTo(a.at),
        EntrySortOrder.oldest => a.at.compareTo(b.at),
        EntrySortOrder.highestRated => b.rating != a.rating
            ? b.rating.compareTo(a.rating)
            : b.at.compareTo(a.at),
        EntrySortOrder.highestCalories => b.calories != a.calories
            ? b.calories.compareTo(a.calories)
            : b.at.compareTo(a.at),
      };
    });
    return filtered;
  }
}

class DaySummary {
  const DaySummary({
    required this.mealCount,
    required this.drinkCount,
    required this.totalCalories,
    required this.totalVolumeMl,
    required this.averageRating,
  });

  factory DaySummary.fromEntries(Iterable<Entry> entries) {
    var meals = 0;
    var drinks = 0;
    var kcal = 0;
    var ml = 0;
    var ratingSum = 0;
    var count = 0;
    for (final entry in entries) {
      count++;
      if (entry.kind == EntryKind.meal) {
        meals++;
      } else {
        drinks++;
      }
      kcal += entry.calories;
      ml += entry.volumeMl;
      ratingSum += entry.rating;
    }
    return DaySummary(
      mealCount: meals,
      drinkCount: drinks,
      totalCalories: kcal,
      totalVolumeMl: ml,
      averageRating: count == 0 ? 0 : ratingSum / count,
    );
  }

  final int mealCount;
  final int drinkCount;
  final int totalCalories;
  final int totalVolumeMl;
  final double averageRating;

  int get totalEntries => mealCount + drinkCount;
}

List<Entry> entriesForDay(
  List<Entry> entries,
  DateTime day, [
  String tag = '',
]) {
  return entries
      .where(
        (e) =>
            dayOf(e.at) == dayOf(day) &&
            (tag.isEmpty || e.tag.toLowerCase() == tag.toLowerCase()),
      )
      .toList();
}

List<Entry> entriesForWeek(List<Entry> entries, DateTime day) {
  final start = mondayOf(day);
  final end = offsetDay(start, 7);
  return entries
      .where((e) => !e.at.isBefore(start) && e.at.isBefore(end))
      .toList();
}

int calculateHydrationStreak(
  List<Entry> entries,
  int targetMl,
  DateTime referenceDay,
) {
  if (targetMl <= 0) return 0;
  var cursor = dayOf(referenceDay);
  final todayMl =
      DaySummary.fromEntries(entriesForDay(entries, cursor)).totalVolumeMl;
  if (todayMl < targetMl) {
    cursor = offsetDay(cursor, -1);
  }
  var streak = 0;
  for (var i = 0; i < 365; i++) {
    final dayMl =
        DaySummary.fromEntries(entriesForDay(entries, cursor)).totalVolumeMl;
    if (dayMl >= targetMl) {
      streak++;
      cursor = offsetDay(cursor, -1);
    } else {
      break;
    }
  }
  return streak;
}
