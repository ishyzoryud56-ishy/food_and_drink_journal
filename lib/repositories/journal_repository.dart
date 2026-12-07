import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/daily_goals.dart';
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

/// Resolves the readable user folder name in Firestore (preferring the user's
/// lowercase email address over a random Auth UID).
String resolveUserDocKey({required String uid, String? email}) {
  final cleanEmail = email?.trim().toLowerCase() ?? '';
  if (cleanEmail.isNotEmpty && !cleanEmail.contains('/')) {
    return cleanEmail;
  }
  return uid;
}

class JournalRepository {
  JournalRepository({
    required this.uid,
    this.email,
    FirebaseFirestore? firestore,
  }) : _userDoc = (firestore ?? FirebaseFirestore.instance)
            .collection('users')
            .doc(resolveUserDocKey(uid: uid, email: email));

  final String uid;
  final String? email;
  final DocumentReference<Map<String, dynamic>> _userDoc;

  CollectionReference<Map<String, dynamic>> get _entries =>
      _userDoc.collection('entries');

  CollectionReference<Map<String, dynamic>> get _presets =>
      _userDoc.collection('presets');

  DocumentReference<Map<String, dynamic>> get _goalsDoc =>
      _userDoc.collection('settings').doc('goals');

  /// Writes basic account details on the parent user document so it displays
  /// as a concrete, readable record in the Firebase Console.
  Future<void> saveUserProfile() {
    return _userDoc.set(
      {
        'email': email ?? '',
        'uid': uid,
        'updatedAt': Timestamp.now(),
      },
      SetOptions(merge: true),
    );
  }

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
          kind: kindStr == 'Drink' ? EntryKind.drink : EntryKind.meal,
          occasion: (d['occasion'] as String?) ?? 'Other',
          tag: (d['tag'] as String?) ?? '',
          notes: (d['notes'] as String?) ?? '',
          at: date,
          rating: ((d['rating'] as num?)?.toInt() ?? 4).clamp(1, 5),
          isFavorite: (d['isFavorite'] as bool?) ?? false,
          calories: ((d['calories'] as num?)?.toInt() ?? 0).clamp(0, 10000),
          volumeMl: ((d['volumeMl'] as num?)?.toInt() ?? 0).clamp(0, 10000),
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
          calories: (d['calories'] as num?)?.toInt() ?? 0,
          volumeMl: (d['volumeMl'] as num?)?.toInt() ?? 0,
          createdAt: ts is Timestamp ? ts.toDate().toLocal() : DateTime.now(),
          pending: doc.metadata.hasPendingWrites,
        );
      }).toList();
    });
  }

  Stream<DailyGoals> watchGoals() {
    return _goalsDoc.snapshots(includeMetadataChanges: true).map((doc) {
      return DailyGoals.fromMap(doc.data());
    });
  }

  String createEntryId(String name, DateTime at) => buildReadableId(name, at);

  String createPresetId(String name, DateTime createdAt) =>
      buildReadableId(name, createdAt);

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
      };

  Future<void> saveEntry(Entry entry, {Entry? original}) async {
    final doc = _entries.doc(entry.id);
    final data = _entryFields(entry);
    if (original == null) {
      await doc.set(data);
      return;
    }
    // Send only fields that changed so concurrent edits on other devices survive.
    final before = _entryFields(original);
    data.removeWhere((key, value) => before[key] == value);
    if (data.isNotEmpty) {
      await doc.update(data);
    }
  }

  Future<void> deleteEntry(String id) => _entries.doc(id).delete();

  Future<void> savePreset(QuickPreset preset) {
    return _presets.doc(preset.id).set({
      'name': preset.name,
      'kind': preset.kind.label,
      'occasion': preset.occasion,
      'tag': preset.tag,
      'calories': preset.calories.clamp(0, 10000),
      'volumeMl': preset.volumeMl.clamp(0, 10000),
      'createdAt': Timestamp.fromDate(preset.createdAt),
    });
  }

  Future<void> deletePreset(String id) => _presets.doc(id).delete();

  Future<void> saveGoals(DailyGoals goals) => _goalsDoc.set(goals.toMap());
}
