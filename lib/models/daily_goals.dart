import 'entry.dart';

/// User-configurable daily hydration, calorie, and meal goals stored in Firestore.
class DailyGoals {
  const DailyGoals({
    this.waterTargetMl = 2200,
    this.calorieTarget = 2000,
    this.mealTarget = 3,
  });

  final int waterTargetMl;
  final int calorieTarget;
  final int mealTarget;

  Map<String, Object> toMap() => {
        'waterTargetMl': waterTargetMl.clamp(250, 15000),
        'calorieTarget': calorieTarget.clamp(500, 15000),
        'mealTarget': mealTarget.clamp(1, 12),
      };

  factory DailyGoals.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const DailyGoals();
    return DailyGoals(
      waterTargetMl:
          ((map['waterTargetMl'] as num?)?.toInt() ?? 2200).clamp(250, 15000),
      calorieTarget:
          ((map['calorieTarget'] as num?)?.toInt() ?? 2000).clamp(500, 15000),
      mealTarget: ((map['mealTarget'] as num?)?.toInt() ?? 3).clamp(1, 12),
    );
  }
}

/// Reusable 1-tap shortcut template supporting full CRUD in Firestore.
class QuickPreset {
  const QuickPreset({
    required this.id,
    required this.name,
    required this.kind,
    required this.occasion,
    this.tag = '',
    this.calories = 0,
    this.volumeMl = 0,
    required this.createdAt,
    this.pending = false,
  });

  final String id;
  final String name;
  final EntryKind kind;
  final String occasion;
  final String tag;
  final int calories;
  final int volumeMl;
  final DateTime createdAt;
  final bool pending;

  Entry toEntry(DateTime timestamp) {
    return Entry(
      id: buildReadableId(name, timestamp),
      name: name,
      kind: kind,
      at: timestamp,
      occasion: occasion,
      tag: tag,
      calories: calories,
      volumeMl: volumeMl,
      rating: 4,
    );
  }
}
