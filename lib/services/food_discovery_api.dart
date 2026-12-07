import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/discovered_item.dart';
import '../models/entry.dart';

class ApiSearchResponse {
  const ApiSearchResponse({
    required this.items,
    this.fromCache = false,
    this.notice,
  });

  final List<DiscoveredItem> items;
  final bool fromCache;
  final String? notice;
}

/// Simple HTTP REST client that queries TheMealDB and TheCocktailDB via GET
/// and falls back to an in-memory cache + built-in starter list when offline.
class FoodDiscoveryApiService {
  FoodDiscoveryApiService({
    http.Client? client,
    this.timeout = const Duration(seconds: 8),
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;
  final Map<String, List<DiscoveredItem>> _cache = {};

  Future<ApiSearchResponse> search({
    required EntryKind kind,
    String query = '',
  }) async {
    final trimmed = query.trim();
    final effectiveQuery = trimmed.isEmpty
        ? (kind == EntryKind.meal ? 'chicken' : 'tea')
        : trimmed;
    final cacheKey = '${kind.name}:${effectiveQuery.toLowerCase()}';

    final uri = kind == EntryKind.meal
        ? Uri.https(
            'www.themealdb.com',
            '/api/json/v1/1/search.php',
            {'s': effectiveQuery},
          )
        : Uri.https(
            'www.thecocktaildb.com',
            '/api/json/v1/1/search.php',
            {'s': effectiveQuery},
          );

    try {
      final response = await _client.get(uri).timeout(timeout);
      if (response.statusCode != 200) {
        return _offlineFallback(
          kind: kind,
          query: trimmed,
          cacheKey: cacheKey,
          reason:
              'Server returned HTTP ${response.statusCode}. Showing saved ideas.',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Unexpected JSON format');
      }

      final rawList = decoded[kind == EntryKind.meal ? 'meals' : 'drinks'];
      final items = <DiscoveredItem>[];
      if (rawList is List) {
        for (final raw in rawList.take(20)) {
          if (raw is Map<String, dynamic>) {
            items.add(
              kind == EntryKind.meal
                  ? DiscoveredItem.fromMealDbJson(raw)
                  : DiscoveredItem.fromCocktailDbJson(raw),
            );
          }
        }
      }

      _cache[cacheKey] = items;
      return ApiSearchResponse(items: items);
    } on TimeoutException {
      return _offlineFallback(
        kind: kind,
        query: trimmed,
        cacheKey: cacheKey,
        reason: 'Request timed out. Showing offline ideas.',
      );
    } on SocketException {
      return _offlineFallback(
        kind: kind,
        query: trimmed,
        cacheKey: cacheKey,
        reason: 'No internet connection. Showing offline ideas.',
      );
    } catch (_) {
      return _offlineFallback(
        kind: kind,
        query: trimmed,
        cacheKey: cacheKey,
        reason: 'Offline mode — showing saved ideas.',
      );
    }
  }

  ApiSearchResponse _offlineFallback({
    required EntryKind kind,
    required String query,
    required String cacheKey,
    required String reason,
  }) {
    final cached = _cache[cacheKey];
    if (cached != null && cached.isNotEmpty) {
      return ApiSearchResponse(items: cached, fromCache: true, notice: reason);
    }

    final pool = <DiscoveredItem>[
      ..._cache.values.expand((list) => list).where((i) => i.kind == kind),
      ..._offlineIdeas.where((i) => i.kind == kind),
    ];

    final needle = query.toLowerCase();
    final seen = <String>{};
    final matches = pool.where((item) {
      if (!seen.add(item.id)) return false;
      if (needle.isEmpty) return true;
      return item.name.toLowerCase().contains(needle) ||
          item.category.toLowerCase().contains(needle);
    }).toList();

    return ApiSearchResponse(items: matches, fromCache: true, notice: reason);
  }

  static const List<DiscoveredItem> _offlineIdeas = [
    DiscoveredItem(
      id: 'offline_meal_1',
      name: 'Grilled Teriyaki Salmon Bowl',
      kind: EntryKind.meal,
      category: 'Seafood',
      originOrGlass: 'Japanese',
      instructions:
          'Pan-sear salmon fillet with teriyaki glaze, steamed rice and vegetables.',
      ingredients: ['180g Salmon', '1 cup Rice', 'Teriyaki sauce', 'Broccoli'],
      suggestedCalories: 510,
      sourceApi: 'Offline Ideas',
    ),
    DiscoveredItem(
      id: 'offline_meal_2',
      name: 'Mediterranean Chickpea Salad',
      kind: EntryKind.meal,
      category: 'Vegetarian',
      originOrGlass: 'Mediterranean',
      instructions:
          'Toss chickpeas, cucumber, tomatoes, feta, olive oil and lemon juice.',
      ingredients: ['1 cup Chickpeas', 'Cucumber', 'Tomatoes', '40g Feta'],
      suggestedCalories: 380,
      sourceApi: 'Offline Ideas',
    ),
    DiscoveredItem(
      id: 'offline_meal_3',
      name: 'Spiced Chicken Rice & Curry',
      kind: EntryKind.meal,
      category: 'Chicken',
      originOrGlass: 'Sri Lankan',
      instructions:
          'Serve spiced roast chicken curry with steamed rice and vegetable sides.',
      ingredients: ['150g Chicken', '1 cup Rice', 'Curry spices', 'Greens'],
      suggestedCalories: 560,
      sourceApi: 'Offline Ideas',
    ),
    DiscoveredItem(
      id: 'offline_drink_1',
      name: 'Iced Oat Milk Latte',
      kind: EntryKind.drink,
      category: 'Coffee',
      originOrGlass: 'Tall Glass',
      instructions: 'Pour espresso over ice and chilled oat milk.',
      ingredients: ['1 shot Espresso', '240ml Oat milk', 'Ice'],
      suggestedCalories: 120,
      suggestedVolumeMl: 300,
      sourceApi: 'Offline Ideas',
    ),
    DiscoveredItem(
      id: 'offline_drink_2',
      name: 'Fresh Lime & Mint Cooler',
      kind: EntryKind.drink,
      category: 'Refreshing',
      originOrGlass: 'Glass',
      instructions: 'Mix fresh lime juice, mint leaves and chilled water.',
      ingredients: ['1 Fresh lime', 'Mint leaves', '280ml Water'],
      suggestedCalories: 45,
      suggestedVolumeMl: 300,
      sourceApi: 'Offline Ideas',
    ),
    DiscoveredItem(
      id: 'offline_drink_3',
      name: 'Ceylon Milk Tea',
      kind: EntryKind.drink,
      category: 'Tea',
      originOrGlass: 'Mug',
      instructions: 'Brew black Ceylon tea leaves with warm milk.',
      ingredients: ['Ceylon tea', '180ml Milk', '70ml Hot water'],
      suggestedCalories: 95,
      suggestedVolumeMl: 250,
      sourceApi: 'Offline Ideas',
    ),
  ];
}
