import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../data/entry.dart';
import '../data/journal_repository.dart';

String explainError(Object error) {
  if (error is FirebaseException) {
    return switch (error.code) {
      'permission-denied' =>
        'Access denied. Check your account and deployed Firestore rules.',
      'unavailable' ||
      'network-request-failed' =>
        'Connection unavailable. Reconnect and try again.',
      'not-found' => 'This entry was removed on another device.',
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' =>
        'Check your email and password.',
      'email-already-in-use' =>
        'This email already has an account. Sign in instead.',
      'weak-password' => 'Use a stronger password.',
      'invalid-email' => 'Enter a valid email address.',
      'too-many-requests' => 'Please wait a moment before trying again.',
      _ => 'Firebase could not finish the request (${error.code}).',
    };
  }
  return 'Unable to read this journal. Check the data format and try again.';
}

class Journal extends ChangeNotifier {
  Journal(this.repository, this.showError) {
    listen();
  }
  final JournalRepository repository;
  final void Function(String) showError;
  StreamSubscription<JournalSnapshot>? subscription;
  List<Entry> entries = [];
  String? readError;
  bool loading = true, cached = false, pending = false, closed = false;
  int writes = 0;

  void listen() {
    subscription?.cancel();
    loading = true;
    readError = null;
    notifyListeners();
    subscription = repository.watch().listen((snapshot) {
      entries = snapshot.entries;
      cached = snapshot.cached;
      pending = snapshot.pending;
      loading = false;
      readError = null;
      notifyListeners();
    }, onError: (Object e) {
      loading = false;
      readError = explainError(e);
      notifyListeners();
    });
  }

  // Firestore waits for server acknowledgement. Keep the form usable offline.
  Future<void> track(Future<void> Function() action) async {
    writes++;
    notifyListeners();
    try {
      await action();
    } catch (e) {
      if (!closed) showError(explainError(e));
    } finally {
      writes--;
      if (!closed) notifyListeners();
    }
  }

  @override
  void dispose() {
    closed = true;
    subscription?.cancel();
    super.dispose();
  }
}
