import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/daily_goals.dart';
import '../models/discovered_item.dart';
import '../models/entry.dart';

class JournalSnapshot {
  const JournalSnapshot({
    required this.entries,
    required this.cached,
    required this.pending,
    required this.pendingCount,
  });

  final List<Entry> entries;
  final bool cached;
  final bool pending;
  final int pendingCount;
}

/// Abstract contract enabling deterministic in-memory unit testing alongside
/// the live Cloud Firestore repository implementation.
abstract class JournalDataSource {
  Stream<JournalSnapshot> watchEntries();
  Stream<List<QuickPreset>> watchPresets();
  Stream<DailyGoals> watchGoals();
  Stream<List<DiscoveredItem>> watchBookmarks();

  String newEntryId();
  String newPresetId();

  Future<void> saveEntry(Entry entry, {Entry? original});
  Future<void> deleteEntry(String id);

  Future<void> savePreset(QuickPreset preset);
  Future<void> deletePreset(String id);

  Future<void> saveGoals(DailyGoals goals);

  Future<void> saveBookmark(DiscoveredItem item);
  Future<void> deleteBookmark(String id);
}

class JournalRepository implements JournalDataSource {
  JournalRepository(String uid, {FirebaseFirestore? firestore})
      : _userDoc = (firestore ?? FirebaseFirestore.instance)
            .collection('users')
            .doc(uid);

  final DocumentReference<Map<String, dynamic>> _userDoc;

  CollectionReference<Map<String, dynamic>> get _entries =>
      _userDoc.collection('entries');

  CollectionReference<Map<String, dynamic>> get _presets =>
      _userDoc.collection('presets');

  CollectionReference<Map<String, dynamic>> get _bookmarks =>
      _userDoc.collection('bookmarks');

  DocumentReference<Map<String, dynamic>> get _goalsDoc =>
      _userDoc.collection('settings').doc('goals');

  @override
  Stream<JournalSnapshot> watchEntries() {
    return _entries
        .orderBy('at', descending: true)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) {
      var pendingDocs = 0;
      final entries = snapshot.docs.map((doc) {
        final d = doc.data();
        final isPending = doc.metadata.hasPendingWrites;
        if (isPending) pendingDocs++;
        final kindStr = (d['kind'] as String?) ?? 'Meal';
        final ts = d['at'];
        final date = ts is Timestamp ? ts.toDate().toLocal() : DateTime.now();

        return Entry(
          id: doc.id,
          name: (d['name'] as String?) ?? 'Untitled',
          kind: EntryKind.values.firstWhere(
            (k) => k.label == kindStr,
            orElse: () => EntryKind.meal,
          ),
          occasion: (d['occasion'] as String?) ?? 'Other',
          tag: (d['tag'] as String?) ?? '',
          notes: (d['notes'] as String?) ?? '',
          at: date,
          rating: ((d['rating'] as num?)?.toInt() ?? 4).clamp(1, 5),
          isFavorite: (d['isFavorite'] as bool?) ?? false,
          calories: ((d['calories'] as num?)?.toInt() ?? 0).clamp(0, 10000),
          volumeMl: ((d['volumeMl'] as num?)?.toInt() ?? 0).clamp(0, 10000),
          price: ((d['price'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 100000.0),
          venue: (d['venue'] as String?) ?? '',
          flavour: FlavourProfile.fromMap(d['flavour']),
          pending: isPending,
        );
      }).toList();

      return JournalSnapshot(
        entries: entries,
        cached: snapshot.metadata.isFromCache,
        pending: snapshot.metadata.hasPendingWrites,
        pendingCount: pendingDocs,
      );
    });
  }

  @override
  Stream<List<QuickPreset>> watchPresets() {
    return _presets
        .orderBy('createdAt', descending: false)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final d = doc.data();
        final ts = d['createdAt'];
        return QuickPreset(
          id: doc.id,
          name: (d['name'] as String?) ?? 'Preset',
          kind: (d['kind'] as String?) == 'Drink'
              ? EntryKind.drink
              : EntryKind.meal,
          occasion: (d['occasion'] as String?) ?? 'Other',
          tag: (d['tag'] as String?) ?? '',
          venue: (d['venue'] as String?) ?? '',
          calories: (d['calories'] as num?)?.toInt() ?? 0,
          volumeMl: (d['volumeMl'] as num?)?.toInt() ?? 0,
          price: (d['price'] as num?)?.toDouble() ?? 0.0,
          notes: (d['notes'] as String?) ?? '',
          createdAt: ts is Timestamp ? ts.toDate().toLocal() : DateTime.now(),
          pending: doc.metadata.hasPendingWrites,
        );
      }).toList();
    });
  }

  @override
  Stream<DailyGoals> watchGoals() {
    return _goalsDoc.snapshots(includeMetadataChanges: true).map((doc) {
      return DailyGoals.fromMap(doc.data());
    });
  }

  @override
  Stream<List<DiscoveredItem>> watchBookmarks() {
    return _bookmarks.snapshots(includeMetadataChanges: true).map((snapshot) {
      return snapshot.docs
          .map((doc) => DiscoveredItem.fromMap(doc.data()))
          .toList();
    });
  }

  @override
  String newEntryId() => _entries.doc().id;

  @override
  String newPresetId() => _presets.doc().id;

  Map<String, Object> _entryFields(Entry entry) => {
        'name': entry.name,
        'kind': entry.kind.label,
        'occasion': entry.occasion,
        'tag': entry.tag,
        'notes': entry.notes,
        'at': Timestamp.fromDate(entry.at),
        'rating': entry.rating.clamp(1, 5),
        'isFavorite': entry.isFavorite,
        'calories': entry.calories.clamp(0, 10000),
        'volumeMl': entry.volumeMl.clamp(0, 10000),
        'price': entry.price.clamp(0.0, 100000.0),
        'venue': entry.venue,
        'flavour': entry.flavour.toMap(),
      };

  @override
  Future<void> saveEntry(Entry entry, {Entry? original}) async {
    final doc = _entries.doc(entry.id);
    final data = _entryFields(entry);
    if (original == null) {
      await doc.set(data);
      return;
    }
    // Submit only modified fields so concurrent edits on another device survive.
    final before = _entryFields(original);
    data.removeWhere((key, value) {
      final previous = before[key];
      if (value is Map && previous is Map) {
        return mapEquals(value, previous);
      }
      return previous == value;
    });
    if (data.isNotEmpty) {
      await doc.update(data);
    }
  }

  @override
  Future<void> deleteEntry(String id) => _entries.doc(id).delete();

  @override
  Future<void> savePreset(QuickPreset preset) {
    return _presets.doc(preset.id).set({
      'name': preset.name,
      'kind': preset.kind.label,
      'occasion': preset.occasion,
      'tag': preset.tag,
      'venue': preset.venue,
      'calories': preset.calories.clamp(0, 10000),
      'volumeMl': preset.volumeMl.clamp(0, 10000),
      'price': preset.price.clamp(0.0, 100000.0),
      'notes': preset.notes,
      'createdAt': Timestamp.fromDate(preset.createdAt),
    });
  }

  @override
  Future<void> deletePreset(String id) => _presets.doc(id).delete();

  @override
  Future<void> saveGoals(DailyGoals goals) => _goalsDoc.set(goals.toMap());

  @override
  Future<void> saveBookmark(DiscoveredItem item) {
    final safeId = item.id.replaceAll('/', '_');
    return _bookmarks.doc(safeId).set(item.toMap());
  }

  @override
  Future<void> deleteBookmark(String id) {
    final safeId = id.replaceAll('/', '_');
    return _bookmarks.doc(safeId).delete();
  }
}
