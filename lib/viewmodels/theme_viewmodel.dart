import 'package:flutter/material.dart';

class ThemeViewModel extends ChangeNotifier {
  ThemeMode _mode = ThemeMode.light;

  ThemeMode get mode => _mode;

  void setMode(ThemeMode next) {
    if (_mode == next) return;
    _mode = next;
    notifyListeners();
  }
}
