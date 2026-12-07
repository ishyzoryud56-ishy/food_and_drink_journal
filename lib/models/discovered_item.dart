import 'entry.dart';

/// Normalised food or drink item retrieved from external REST APIs
/// (TheMealDB / TheCocktailDB) or restored from offline JSON cache / bookmarks.
class DiscoveredItem {
  const DiscoveredItem({
    required this.id,
    required this.name,
    required this.kind,
    required this.category,
    required this.originOrGlass,
    required this.instructions,
    this.thumbnailUrl = '',
    this.ingredients = const [],
    this.suggestedCalories = 0,
    this.suggestedVolumeMl = 0,
    this.sourceApi = 'TheMealDB',
  });

  final String id;
  final String name;
  final EntryKind kind;
  final String category;
  final String originOrGlass;
  final String instructions;
  final String thumbnailUrl;
  final List<String> ingredients;
  final int suggestedCalories;
  final int suggestedVolumeMl;
  final String sourceApi;

  factory DiscoveredItem.fromMealDbJson(Map<String, dynamic> json) {
    final ingredients = _extractIngredients(json, 20);
    final category = (json['strCategory'] as String?)?.trim() ?? 'Meal';
    final estimatedCalories = switch (category.toLowerCase()) {
      'dessert' => 420,
      'beef' || 'pork' || 'lamb' => 580,
      'pasta' => 520,
      'seafood' || 'vegetarian' || 'vegan' => 390,
      'breakfast' => 360,
      'side' || 'starter' => 240,
      _ => 460,
    };

    return DiscoveredItem(
      id: 'meal_${json['idMeal'] ?? json['strMeal']}',
      name: ((json['strMeal'] as String?) ?? 'Chef Special').trim(),
      kind: EntryKind.meal,
      category: category,
      originOrGlass: ((json['strArea'] as String?) ?? 'International').trim(),
      instructions: ((json['strInstructions'] as String?) ?? '').trim(),
      thumbnailUrl: ((json['strMealThumb'] as String?) ?? '').trim(),
      ingredients: ingredients,
      suggestedCalories: estimatedCalories,
      suggestedVolumeMl: 0,
      sourceApi: 'TheMealDB',
    );
  }

  factory DiscoveredItem.fromCocktailDbJson(Map<String, dynamic> json) {
    final ingredients = _extractIngredients(json, 15);
    final alcoholic = ((json['strAlcoholic'] as String?) ?? '').toLowerCase();
    final category = (json['strCategory'] as String?)?.trim() ?? 'Beverage';
    final isNonAlcoholic = alcoholic.contains('non');

    return DiscoveredItem(
      id: 'drink_${json['idDrink'] ?? json['strDrink']}',
      name: ((json['strDrink'] as String?) ?? 'House Beverage').trim(),
      kind: EntryKind.drink,
      category: category,
      originOrGlass:
          ((json['strGlass'] as String?) ?? 'Standard Glass').trim(),
      instructions: ((json['strInstructions'] as String?) ?? '').trim(),
      thumbnailUrl: ((json['strDrinkThumb'] as String?) ?? '').trim(),
      ingredients: ingredients,
      suggestedCalories: isNonAlcoholic ? 110 : 185,
      suggestedVolumeMl: isNonAlcoholic ? 300 : 220,
      sourceApi: 'TheCocktailDB',
    );
  }

  static List<String> _extractIngredients(
    Map<String, dynamic> json,
    int maxCount,
  ) {
    final items = <String>[];
    for (var i = 1; i <= maxCount; i++) {
      final rawIng = (json['strIngredient$i'] as String?)?.trim() ?? '';
      if (rawIng.isEmpty) continue;
      final rawMeasure = (json['strMeasure$i'] as String?)?.trim() ?? '';
      items.add(rawMeasure.isEmpty ? rawIng : '$rawMeasure $rawIng');
    }
    return items;
  }

  Map<String, Object> toMap() => {
        'id': id,
        'name': name,
        'kind': kind.label,
        'category': category,
        'originOrGlass': originOrGlass,
        'instructions':
            instructions.length > 900 ? instructions.substring(0, 900) : instructions,
        'thumbnailUrl': thumbnailUrl,
        'ingredients': ingredients.take(20).toList(),
        'suggestedCalories': suggestedCalories,
        'suggestedVolumeMl': suggestedVolumeMl,
        'sourceApi': sourceApi,
      };

  factory DiscoveredItem.fromMap(Map<String, dynamic> map) {
    final rawIngredients = map['ingredients'];
    return DiscoveredItem(
      id: (map['id'] as String?) ?? '',
      name: (map['name'] as String?) ?? 'Item',
      kind: (map['kind'] as String?) == 'Drink'
          ? EntryKind.drink
          : EntryKind.meal,
      category: (map['category'] as String?) ?? 'General',
      originOrGlass: (map['originOrGlass'] as String?) ?? '',
      instructions: (map['instructions'] as String?) ?? '',
      thumbnailUrl: (map['thumbnailUrl'] as String?) ?? '',
      ingredients: rawIngredients is List
          ? rawIngredients.whereType<String>().toList()
          : const [],
      suggestedCalories: (map['suggestedCalories'] as num?)?.toInt() ?? 0,
      suggestedVolumeMl: (map['suggestedVolumeMl'] as num?)?.toInt() ?? 0,
      sourceApi: (map['sourceApi'] as String?) ?? 'TheMealDB',
    );
  }
}
