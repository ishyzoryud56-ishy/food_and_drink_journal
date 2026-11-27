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

  return 'Unable to complete the request. Please try again.';
}

class Journal extends ChangeNotifier {
  Journal(this.repository, this.showMessage) {
    listen();
  }

  final JournalRepository repository;
  final void Function(String) showMessage;

  StreamSubscription<JournalSnapshot>? subscription;
  List<Entry> entries = [];
  String? readError;

  bool loading = true;
  bool cached = false;
  bool pending = false;
  bool closed = false;
  int writes = 0;

  void listen() {
    subscription?.cancel();

    loading = true;
    readError = null;
    notifyListeners();

    subscription = repository.watch().listen(
      (snapshot) {
        if (closed) return;

        entries = snapshot.entries;
        cached = snapshot.cached;
        pending = snapshot.pending;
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
  }

  Future<void> track(
    Future<void> Function() action, {
    String? successMessage,
  }) async {
    writes++;
    notifyListeners();

    try {
      await action();

      if (!closed && successMessage != null) {
        showMessage(successMessage);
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

  @override
  void dispose() {
    closed = true;
    subscription?.cancel();
    super.dispose();
  }
}
