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

/// Builds the full Monday-aligned calendar grid covering [month] (35 or 42 days)
/// for the expandable Month Calendar Date Selector.
List<DateTime> daysInMonthGrid(DateTime month) {
  final first = firstOfMonth(month);
  final gridStart = mondayOf(first);
  final nextMonth = DateTime(month.year, month.month + 1, 1);
  final lastDay = offsetDay(nextMonth, -1);
  final totalDays = lastDay.difference(gridStart).inDays + 1;
  final weeks = (totalDays / 7).ceil();
  return List.generate(weeks * 7, (index) => offsetDay(gridStart, index));
}

/// Five-axis sensory tasting profile scored from 0 (none) to 5 (intense).
class FlavourProfile {
  const FlavourProfile({
    this.sweet = 0,
    this.savoury = 0,
    this.spicy = 0,
    this.rich = 0,
    this.refreshing = 0,
  });

  static const labels = ['Sweet', 'Savoury', 'Spicy', 'Rich', 'Refreshing'];

  final int sweet;
  final int savoury;
  final int spicy;
  final int rich;
  final int refreshing;

  List<int> get axes => [sweet, savoury, spicy, rich, refreshing];

  bool get hasValues => axes.any((score) => score > 0);

  String get dominantLabel {
    if (!hasValues) return 'Unrated palate';
    final maxScore = axes.reduce((a, b) => a > b ? a : b);
    final top = <String>[];
    for (var i = 0; i < axes.length; i++) {
      if (axes[i] == maxScore) top.add(labels[i]);
    }
    return top.take(2).join(' & ');
  }

  FlavourProfile copyWith({
    int? sweet,
    int? savoury,
    int? spicy,
    int? rich,
    int? refreshing,
  }) {
    return FlavourProfile(
      sweet: _clamp(sweet ?? this.sweet),
      savoury: _clamp(savoury ?? this.savoury),
      spicy: _clamp(spicy ?? this.spicy),
      rich: _clamp(rich ?? this.rich),
      refreshing: _clamp(refreshing ?? this.refreshing),
    );
  }

  Map<String, int> toMap() => {
        'sweet': _clamp(sweet),
        'savoury': _clamp(savoury),
        'spicy': _clamp(spicy),
        'rich': _clamp(rich),
        'refreshing': _clamp(refreshing),
      };

  factory FlavourProfile.fromMap(Object? raw) {
    if (raw is! Map) return const FlavourProfile();
    return FlavourProfile(
      sweet: _clamp((raw['sweet'] as num?)?.toInt() ?? 0),
      savoury: _clamp((raw['savoury'] as num?)?.toInt() ?? 0),
      spicy: _clamp((raw['spicy'] as num?)?.toInt() ?? 0),
      rich: _clamp((raw['rich'] as num?)?.toInt() ?? 0),
      refreshing: _clamp((raw['refreshing'] as num?)?.toInt() ?? 0),
    );
  }

  static FlavourProfile average(Iterable<FlavourProfile> profiles) {
    final active = profiles.where((p) => p.hasValues).toList();
    if (active.isEmpty) return const FlavourProfile();
    var sw = 0, sa = 0, sp = 0, ri = 0, re = 0;
    for (final p in active) {
      sw += p.sweet;
      sa += p.savoury;
      sp += p.spicy;
      ri += p.rich;
      re += p.refreshing;
    }
    final n = active.length;
    return FlavourProfile(
      sweet: (sw / n).round(),
      savoury: (sa / n).round(),
      spicy: (sp / n).round(),
      rich: (ri / n).round(),
      refreshing: (re / n).round(),
    );
  }

  static int _clamp(int value) => value.clamp(0, 5);

  @override
  bool operator ==(Object other) =>
      other is FlavourProfile &&
      other.sweet == sweet &&
      other.savoury == savoury &&
      other.spicy == spicy &&
      other.rich == rich &&
      other.refreshing == refreshing;

  @override
  int get hashCode => Object.hash(sweet, savoury, spicy, rich, refreshing);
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
    this.price = 0.0,
    this.venue = '',
    this.flavour = const FlavourProfile(),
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
  final double price;
  final String venue;
  final FlavourProfile flavour;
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
    double? price,
    String? venue,
    FlavourProfile? flavour,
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
      price: price ?? this.price,
      venue: venue ?? this.venue,
      flavour: flavour ?? this.flavour,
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
        final haystack = [
          entry.name,
          entry.tag,
          entry.venue,
          entry.notes,
          entry.occasion,
        ].join(' ').toLowerCase();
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
    required this.totalSpend,
    required this.averageRating,
  });

  factory DaySummary.fromEntries(Iterable<Entry> entries) {
    var meals = 0;
    var drinks = 0;
    var kcal = 0;
    var ml = 0;
    var spend = 0.0;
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
      spend += entry.price;
      ratingSum += entry.rating;
    }
    return DaySummary(
      mealCount: meals,
      drinkCount: drinks,
      totalCalories: kcal,
      totalVolumeMl: ml,
      totalSpend: spend,
      averageRating: count == 0 ? 0 : ratingSum / count,
    );
  }

  final int mealCount;
  final int drinkCount;
  final int totalCalories;
  final int totalVolumeMl;
  final double totalSpend;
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

/// Counts consecutive days ending on [referenceDay] (or yesterday if today is
/// still in progress) where total logged drink volume reached [targetMl].
int calculateHydrationStreak(
  List<Entry> entries,
  int targetMl,
  DateTime referenceDay,
) {
  if (targetMl <= 0) return 0;
  var cursor = dayOf(referenceDay);
  var todayMl = DaySummary.fromEntries(entriesForDay(entries, cursor))
      .totalVolumeMl;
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
