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

/// REST API client integrating TheMealDB and TheCocktailDB over HTTPS GET
/// with automatic local JSON disk caching for offline resilience.
class FoodDiscoveryApiService {
  FoodDiscoveryApiService({
    http.Client? client,
    File? cacheFile,
    this.timeout = const Duration(seconds: 8),
  })  : _client = client ?? http.Client(),
        _cacheFile = cacheFile ??
            File('${Directory.systemTemp.path}/fdj_discovery_cache_v2.json');

  final http.Client _client;
  final File _cacheFile;
  final Duration timeout;

  final Map<String, List<DiscoveredItem>> _memoryCache = {};
  bool _diskLoaded = false;

  Future<ApiSearchResponse> search({
    required EntryKind kind,
    String query = '',
  }) async {
    await _ensureDiskLoaded();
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
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return _fallbackFromCache(
          kind: kind,
          query: trimmed,
          cacheKey: cacheKey,
          reason:
              'Catalog server returned HTTP ${response.statusCode}. Showing offline cache.',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Unexpected JSON root from catalog API.');
      }

      final rawList =
          decoded[kind == EntryKind.meal ? 'meals' : 'drinks'];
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

      _memoryCache[cacheKey] = items;
      unawaited(_persistDiskCache());
      return ApiSearchResponse(items: items);
    } on TimeoutException {
      return _fallbackFromCache(
        kind: kind,
        query: trimmed,
        cacheKey: cacheKey,
        reason: 'Request timed out. Showing cached offline items.',
      );
    } on SocketException {
      return _fallbackFromCache(
        kind: kind,
        query: trimmed,
        cacheKey: cacheKey,
        reason: 'No internet connection. Showing cached offline items.',
      );
    } on http.ClientException {
      return _fallbackFromCache(
        kind: kind,
        query: trimmed,
        cacheKey: cacheKey,
        reason: 'Network unavailable. Showing cached offline items.',
      );
    } on FormatException {
      return _fallbackFromCache(
        kind: kind,
        query: trimmed,
        cacheKey: cacheKey,
        reason: 'Received an invalid API response. Showing cached offline items.',
      );
    } catch (_) {
      return _fallbackFromCache(
        kind: kind,
        query: trimmed,
        cacheKey: cacheKey,
        reason: 'Could not reach catalog API. Showing cached offline items.',
      );
    }
  }

  ApiSearchResponse _fallbackFromCache({
    required EntryKind kind,
    required String query,
    required String cacheKey,
    required String reason,
  }) {
    final direct = _memoryCache[cacheKey];
    if (direct != null && direct.isNotEmpty) {
      return ApiSearchResponse(
        items: direct,
        fromCache: true,
        notice: reason,
      );
    }

    // Search across all previously cached entries + built-in starter catalog.
    final pool = <String, DiscoveredItem>{};
    for (final list in _memoryCache.values) {
      for (final item in list) {
        if (item.kind == kind) pool[item.id] = item;
      }
    }
    for (final item in _offlineSeedCatalog) {
      if (item.kind == kind) pool.putIfAbsent(item.id, () => item);
    }

    final needle = query.toLowerCase();
    final matches = pool.values.where((item) {
      if (needle.isEmpty) return true;
      return item.name.toLowerCase().contains(needle) ||
          item.category.toLowerCase().contains(needle) ||
          item.ingredients.any((i) => i.toLowerCase().contains(needle));
    }).toList();

    return ApiSearchResponse(
      items: matches,
      fromCache: true,
      notice: reason,
    );
  }

  Future<void> _ensureDiskLoaded() async {
    if (_diskLoaded) return;
    _diskLoaded = true;
    try {
      if (!await _cacheFile.exists()) return;
      final content = await _cacheFile.readAsString();
      final decoded = jsonDecode(content);
      if (decoded is Map<String, dynamic>) {
        decoded.forEach((key, value) {
          if (value is List) {
            _memoryCache[key] = value
                .whereType<Map<String, dynamic>>()
                .map(DiscoveredItem.fromMap)
                .toList();
          }
        });
      }
    } catch (_) {
      // Ignore corrupt cache files and overwrite on next successful fetch.
    }
  }

  Future<void> _persistDiskCache() async {
    try {
      final encoded = <String, Object>{};
      for (final entry in _memoryCache.entries.take(30)) {
        encoded[entry.key] = entry.value.map((e) => e.toMap()).toList();
      }
      await _cacheFile.writeAsString(jsonEncode(encoded), flush: true);
    } catch (_) {
      // Disk cache persistence is best-effort.
    }
  }

  static const List<DiscoveredItem> _offlineSeedCatalog = [
    DiscoveredItem(
      id: 'seed_meal_1',
      name: 'Grilled Teriyaki Salmon Bowl',
      kind: EntryKind.meal,
      category: 'Seafood',
      originOrGlass: 'Japanese',
      instructions:
          'Pan-sear salmon fillet with mirin, soy glaze, steamed jasmine rice and edamame.',
      ingredients: ['180g Salmon', '1 cup Rice', '2 tbsp Teriyaki sauce', 'Edamame'],
      suggestedCalories: 510,
      sourceApi: 'Offline Catalog',
    ),
    DiscoveredItem(
      id: 'seed_meal_2',
      name: 'Mediterranean Chickpea Salad',
      kind: EntryKind.meal,
      category: 'Vegetarian',
      originOrGlass: 'Mediterranean',
      instructions:
          'Toss chickpeas, cucumber, cherry tomatoes, feta, olive oil and lemon juice.',
      ingredients: ['1 cup Chickpeas', 'Cucumber', 'Cherry tomatoes', '40g Feta'],
      suggestedCalories: 380,
      sourceApi: 'Offline Catalog',
    ),
    DiscoveredItem(
      id: 'seed_meal_3',
      name: 'Spiced Chicken Kottu',
      kind: EntryKind.meal,
      category: 'Chicken',
      originOrGlass: 'Sri Lankan',
      instructions:
          'Chop godamba roti on a hot griddle with spiced roast chicken, vegetables and curry gravy.',
      ingredients: ['2 Godamba roti', '150g Chicken', 'Carrot & leeks', 'Curry gravy'],
      suggestedCalories: 590,
      sourceApi: 'Offline Catalog',
    ),
    DiscoveredItem(
      id: 'seed_drink_1',
      name: 'Iced Matcha Oat Latte',
      kind: EntryKind.drink,
      category: 'Tea & Coffee',
      originOrGlass: 'Tall Glass',
      instructions:
          'Whisk ceremonial matcha with warm water, pour over ice and chilled oat milk.',
      ingredients: ['2g Matcha powder', '60ml Warm water', '240ml Oat milk', 'Ice'],
      suggestedCalories: 130,
      suggestedVolumeMl: 320,
      sourceApi: 'Offline Catalog',
    ),
    DiscoveredItem(
      id: 'seed_drink_2',
      name: 'Fresh Lime & Mint Cooler',
      kind: EntryKind.drink,
      category: 'Refreshing',
      originOrGlass: 'Highball Glass',
      instructions:
          'Muddle fresh mint leaves and lime juice, top with chilled sparkling water.',
      ingredients: ['1 Fresh lime', '8 Mint leaves', '280ml Sparkling water'],
      suggestedCalories: 45,
      suggestedVolumeMl: 300,
      sourceApi: 'Offline Catalog',
    ),
    DiscoveredItem(
      id: 'seed_drink_3',
      name: 'Ceylon Cinnamon Chai',
      kind: EntryKind.drink,
      category: 'Hot Tea',
      originOrGlass: 'Ceramic Mug',
      instructions:
          'Simmer black tea with crushed Ceylon cinnamon, cardamom pods and steamed milk.',
      ingredients: ['Ceylon black tea', 'Cinnamon quill', '2 Cardamom pods', '180ml Milk'],
      suggestedCalories: 110,
      suggestedVolumeMl: 250,
      sourceApi: 'Offline Catalog',
    ),
  ];
}
