import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../models/daily_goals.dart';
import '../models/discovered_item.dart';
import '../models/entry.dart';
import '../repositories/journal_repository.dart';

String explainError(Object error) {
  if (error is FirebaseException) {
    return switch (error.code) {
      'permission-denied' =>
        'Access denied. Check your account and deployed Firestore rules.',
      'unavailable' || 'network-request-failed' =>
        'Connection unavailable. Reconnect and try again.',
      'not-found' => 'This record was removed on another device.',
      'invalid-credential' || 'wrong-password' || 'user-not-found' =>
        'Check your email and password.',
      'email-already-in-use' =>
        'This email already has an account. Sign in instead.',
      'weak-password' => 'Use a stronger password (at least 6 characters).',
      'invalid-email' => 'Enter a valid email address.',
      'too-many-requests' => 'Please wait a moment before trying again.',
      _ => 'Firebase could not finish the request (${error.code}).',
    };
  }
  return 'Unable to complete the request. Please try again.';
}

class JournalViewModel extends ChangeNotifier {
  JournalViewModel(this.repository, this.showMessage) {
    listen();
  }

  final JournalDataSource repository;
  final void Function(String message, {VoidCallback? onUndo}) showMessage;

  StreamSubscription<JournalSnapshot>? _entriesSub;
  StreamSubscription<List<QuickPreset>>? _presetsSub;
  StreamSubscription<DailyGoals>? _goalsSub;
  StreamSubscription<List<DiscoveredItem>>? _bookmarksSub;

  List<Entry> entries = [];
  List<QuickPreset> presets = [];
  List<DiscoveredItem> bookmarks = [];
  DailyGoals goals = const DailyGoals();

  DateTime selectedDate = dayOf(DateTime.now());
  EntryFilter filter = const EntryFilter();
  bool searchAcrossAllDates = false;

  String? readError;
  bool loading = true;
  bool cached = false;
  bool pending = false;
  int pendingCount = 0;
  bool closed = false;
  int writes = 0;

  Entry? _lastDeleted;

  bool get hasPendingChanges => pending || writes > 0;

  void listen() {
    _entriesSub?.cancel();
    _presetsSub?.cancel();
    _goalsSub?.cancel();
    _bookmarksSub?.cancel();

    loading = true;
    readError = null;
    notifyListeners();

    _entriesSub = repository.watchEntries().listen(
      (snapshot) {
        if (closed) return;
        entries = snapshot.entries;
        cached = snapshot.cached;
        pending = snapshot.pending;
        pendingCount = snapshot.pendingCount;
        loading = false;
        readError = null;
        notifyListeners();
      },
      onError: (Object error) {
        if (closed) return;
        loading = false;
        readError = explainError(error);
        notifyListeners();
      },
    );

    _presetsSub = repository.watchPresets().listen((items) {
      if (closed) return;
      presets = items;
      notifyListeners();
    }, onError: (_) {});

    _goalsSub = repository.watchGoals().listen((value) {
      if (closed) return;
      goals = value;
      notifyListeners();
    }, onError: (_) {});

    _bookmarksSub = repository.watchBookmarks().listen((items) {
      if (closed) return;
      bookmarks = items;
      notifyListeners();
    }, onError: (_) {});
  }

  void selectDate(DateTime date) {
    selectedDate = dayOf(date);
    notifyListeners();
  }

  void updateFilter(EntryFilter next) {
    filter = next;
    notifyListeners();
  }

  void toggleSearchScope(bool allDates) {
    searchAcrossAllDates = allDates;
    notifyListeners();
  }

  void resetFilters() {
    filter = const EntryFilter();
    searchAcrossAllDates = false;
    notifyListeners();
  }

  List<String> get availableTags {
    final set = entries
        .map((e) => e.tag.trim())
        .where((t) => t.isNotEmpty)
        .toSet()
        .toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return set;
  }

  List<Entry> get filteredHistoryEntries {
    final base =
        searchAcrossAllDates ? entries : entriesForDay(entries, selectedDate);
    return filter.apply(base);
  }

  DaySummary summaryForDay(DateTime date) =>
      DaySummary.fromEntries(entriesForDay(entries, date));

  int get hydrationStreak =>
      calculateHydrationStreak(entries, goals.waterTargetMl, DateTime.now());

  bool isBookmarked(String id) => bookmarks.any((b) => b.id == id);

  Future<void> track(
    Future<void> Function() action, {
    String? successMessage,
    VoidCallback? onUndo,
  }) async {
    writes++;
    notifyListeners();

    try {
      await action();
      if (!closed && successMessage != null) {
        showMessage(successMessage, onUndo: onUndo);
      }
    } catch (e) {
      if (!closed) {
        showMessage(explainError(e));
      }
    } finally {
      writes--;
      if (!closed) {
        notifyListeners();
      }
    }
  }

  Future<void> quickAddWater({int ml = 250, DateTime? forDate}) {
    final now = DateTime.now();
    final target = forDate ?? now;
    final at = DateTime(
      target.year,
      target.month,
      target.day,
      now.hour,
      now.minute,
    );
    final entry = Entry(
      id: repository.newEntryId(),
      name: 'Fresh Water ($ml ml)',
      kind: EntryKind.drink,
      occasion: 'Other',
      tag: 'Hydration',
      volumeMl: ml,
      calories: 0,
      rating: 5,
      flavour: const FlavourProfile(refreshing: 5),
      at: at,
    );
    return track(
      () => repository.saveEntry(entry),
      successMessage: 'Logged +$ml ml water.',
    );
  }

  Future<void> logFromPreset(QuickPreset preset, {DateTime? forDate}) {
    final now = DateTime.now();
    final target = forDate ?? now;
    final at = DateTime(
      target.year,
      target.month,
      target.day,
      now.hour,
      now.minute,
    );
    final entry = preset.toEntry(
      newId: repository.newEntryId(),
      timestamp: at,
    );
    return track(
      () => repository.saveEntry(entry),
      successMessage: 'Logged "${preset.name}" to journal.',
    );
  }

  Future<void> logAgainToday(Entry source) {
    final now = DateTime.now();
    final copy = source.copyWith(
      id: repository.newEntryId(),
      at: now,
      pending: false,
    );
    return track(
      () => repository.saveEntry(copy),
      successMessage: 'Logged "${source.name}" again for today.',
    );
  }

  Future<void> toggleFavorite(Entry entry) {
    final updated = entry.copyWith(isFavorite: !entry.isFavorite);
    return track(
      () => repository.saveEntry(updated, original: entry),
      successMessage: updated.isFavorite
          ? 'Added to favourites.'
          : 'Removed from favourites.',
    );
  }

  Future<void> deleteEntryWithUndo(Entry entry) {
    _lastDeleted = entry;
    return track(
      () => repository.deleteEntry(entry.id),
      successMessage: 'Deleted "${entry.name}".',
      onUndo: () {
        final restore = _lastDeleted;
        if (restore != null) {
          _lastDeleted = null;
          unawaited(
            track(
              () => repository.saveEntry(restore),
              successMessage: 'Restored "${restore.name}".',
            ),
          );
        }
      },
    );
  }

  Future<void> saveEntryAsPreset(Entry entry) {
    final preset = QuickPreset(
      id: repository.newPresetId(),
      name: entry.name,
      kind: entry.kind,
      occasion: entry.occasion,
      tag: entry.tag,
      venue: entry.venue,
      calories: entry.calories,
      volumeMl: entry.volumeMl,
      price: entry.price,
      notes: entry.notes,
      createdAt: DateTime.now(),
    );
    return track(
      () => repository.savePreset(preset),
      successMessage: 'Saved "${entry.name}" to Quick-Log Presets.',
    );
  }

  Future<void> toggleBookmark(DiscoveredItem item) {
    final exists = isBookmarked(item.id);
    return track(
      () => exists
          ? repository.deleteBookmark(item.id)
          : repository.saveBookmark(item),
      successMessage: exists
          ? 'Removed "${item.name}" from offline bookmarks.'
          : 'Saved "${item.name}" for offline viewing.',
    );
  }

  @override
  void dispose() {
    closed = true;
    _entriesSub?.cancel();
    _presetsSub?.cancel();
    _goalsSub?.cancel();
    _bookmarksSub?.cancel();
    super.dispose();
  }
}
