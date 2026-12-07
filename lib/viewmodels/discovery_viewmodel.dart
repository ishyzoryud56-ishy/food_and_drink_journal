import 'package:flutter/foundation.dart';

import '../models/discovered_item.dart';
import '../models/entry.dart';
import '../services/food_discovery_api.dart';

class DiscoveryViewModel extends ChangeNotifier {
  DiscoveryViewModel({FoodDiscoveryApiService? api})
      : _api = api ?? FoodDiscoveryApiService();

  final FoodDiscoveryApiService _api;

  EntryKind selectedKind = EntryKind.meal;
  String query = '';
  List<DiscoveredItem> results = [];
  bool loading = false;
  bool fromCache = false;
  String? notice;
  bool _initialised = false;

  Future<void> ensureLoaded() async {
    if (_initialised) return;
    _initialised = true;
    await search();
  }

  Future<void> setKind(EntryKind kind) async {
    if (selectedKind == kind) return;
    selectedKind = kind;
    notifyListeners();
    await search(query);
  }

  Future<void> search([String? newQuery]) async {
    if (newQuery != null) {
      query = newQuery;
    }
    loading = true;
    notice = null;
    notifyListeners();

    final response = await _api.search(kind: selectedKind, query: query);
    results = response.items;
    fromCache = response.fromCache;
    notice = response.notice;
    loading = false;
    notifyListeners();
  }
}
