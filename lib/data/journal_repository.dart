import 'package:cloud_firestore/cloud_firestore.dart';
import 'entry.dart';

class JournalSnapshot {
  JournalSnapshot(this.entries, this.cached, this.pending);
  final List<Entry> entries;
  final bool cached, pending;
}

class JournalRepository {
  JournalRepository(String uid)
      : records = FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('entries');
  final CollectionReference<Map<String, dynamic>> records;

  Stream<JournalSnapshot> watch() => records
          .orderBy('at', descending: true)
          .snapshots(includeMetadataChanges: true)
          .map((snapshot) {
        final entries = snapshot.docs.map((doc) {
          final d = doc.data();
          return Entry(
              id: doc.id,
              name: d['name'] as String,
              kind: EntryKind.values.firstWhere((k) => k.label == d['kind']),
              occasion: d['occasion'] as String,
              tag: d['tag'] as String,
              notes: d['notes'] as String,
              at: (d['at'] as Timestamp).toDate().toLocal(),
              pending: doc.metadata.hasPendingWrites);
        }).toList();
        return JournalSnapshot(entries, snapshot.metadata.isFromCache,
            snapshot.metadata.hasPendingWrites);
      });

  String newId() => records.doc().id;

  Map<String, Object> _fields(Entry entry) => {
        'name': entry.name,
        'kind': entry.kind.label,
        'tag': entry.tag,
        'occasion': entry.occasion,
        'notes': entry.notes,
        'at': Timestamp.fromDate(entry.at)
      };

  Future<void> save(Entry entry, {Entry? original}) async {
    final doc = records.doc(entry.id);
    final data = _fields(entry);
    if (original == null) {
      await doc.set(data);
      return;
    }
    // Preserve unrelated edits made on another device.
    final before = _fields(original);
    data.removeWhere((key, value) => before[key] == value);
    if (data.isNotEmpty) await doc.update(data);
  }

  Future<void> delete(String id) => records.doc(id).delete();
}
