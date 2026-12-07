import 'entry.dart';

/// User-configurable daily wellness and nutrition targets stored in Firestore.
class DailyGoals {
  const DailyGoals({
    this.waterTargetMl = 2200,
    this.calorieTarget = 2000,
    this.mealTarget = 3,
    this.currency = '£',
  });

  final int waterTargetMl;
  final int calorieTarget;
  final int mealTarget;
  final String currency;

  DailyGoals copyWith({
    int? waterTargetMl,
    int? calorieTarget,
    int? mealTarget,
    String? currency,
  }) {
    return DailyGoals(
      waterTargetMl: waterTargetMl ?? this.waterTargetMl,
      calorieTarget: calorieTarget ?? this.calorieTarget,
      mealTarget: mealTarget ?? this.mealTarget,
      currency: currency ?? this.currency,
    );
  }

  Map<String, Object> toMap() => {
        'waterTargetMl': waterTargetMl.clamp(250, 15000),
        'calorieTarget': calorieTarget.clamp(500, 15000),
        'mealTarget': mealTarget.clamp(1, 12),
        'currency': currency.trim().isEmpty ? '£' : currency.trim(),
      };

  factory DailyGoals.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const DailyGoals();
    return DailyGoals(
      waterTargetMl:
          ((map['waterTargetMl'] as num?)?.toInt() ?? 2200).clamp(250, 15000),
      calorieTarget:
          ((map['calorieTarget'] as num?)?.toInt() ?? 2000).clamp(500, 15000),
      mealTarget: ((map['mealTarget'] as num?)?.toInt() ?? 3).clamp(1, 12),
      currency: (map['currency'] as String?)?.trim().isNotEmpty == true
          ? (map['currency'] as String).trim()
          : '£',
    );
  }
}

/// Reusable quick-log template supporting full user CRUD in Firestore.
class QuickPreset {
  const QuickPreset({
    required this.id,
    required this.name,
    required this.kind,
    required this.occasion,
    this.tag = '',
    this.venue = '',
    this.calories = 0,
    this.volumeMl = 0,
    this.price = 0.0,
    this.notes = '',
    required this.createdAt,
    this.pending = false,
  });

  final String id;
  final String name;
  final EntryKind kind;
  final String occasion;
  final String tag;
  final String venue;
  final int calories;
  final int volumeMl;
  final double price;
  final String notes;
  final DateTime createdAt;
  final bool pending;

  Entry toEntry({
    required String newId,
    required DateTime timestamp,
  }) {
    return Entry(
      id: newId,
      name: name,
      kind: kind,
      at: timestamp,
      occasion: occasion,
      tag: tag,
      venue: venue,
      calories: calories,
      volumeMl: volumeMl,
      price: price,
      notes: notes,
      rating: 4,
    );
  }

  QuickPreset copyWith({
    String? id,
    String? name,
    EntryKind? kind,
    String? occasion,
    String? tag,
    String? venue,
    int? calories,
    int? volumeMl,
    double? price,
    String? notes,
    DateTime? createdAt,
    bool? pending,
  }) {
    return QuickPreset(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      occasion: occasion ?? this.occasion,
      tag: tag ?? this.tag,
      venue: venue ?? this.venue,
      calories: calories ?? this.calories,
      volumeMl: volumeMl ?? this.volumeMl,
      price: price ?? this.price,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      pending: pending ?? this.pending,
    );
  }
}
