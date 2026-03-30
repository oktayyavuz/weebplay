import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app_theme.dart';

class ThemeNotifier extends Notifier<Color> {
  @override
  Color build() {
    return AppTheme.accentNeon; 
  }

  void setColor(Color color) {
    state = color;
  }
}

final themeProvider = NotifierProvider<ThemeNotifier, Color>(() {
  return ThemeNotifier();
});

