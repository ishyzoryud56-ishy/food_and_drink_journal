import 'dart:io';

import 'package:flutter/material.dart';

class ThemeViewModel extends ChangeNotifier {
  ThemeViewModel({File? storageFile})
      : _file = storageFile ??
            File('${Directory.systemTemp.path}/fdj_theme_mode.txt') {
    _load();
  }

  final File _file;
  ThemeMode _mode = ThemeMode.light;

  ThemeMode get mode => _mode;

  Future<void> _load() async {
    try {
      if (!await _file.exists()) return;
      final saved = (await _file.readAsString()).trim();
      final matched = ThemeMode.values
          .where((m) => m.name == saved)
          .firstOrNull;
      if (matched != null && matched != _mode) {
        _mode = matched;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> setMode(ThemeMode next) async {
    if (_mode == next) return;
    _mode = next;
    notifyListeners();
    try {
      await _file.writeAsString(next.name, flush: true);
    } catch (_) {}
  }
}
