import 'package:flutter/material.dart';

class ECUThemeScope extends InheritedWidget {
  const ECUThemeScope({
    super.key,
    required this.isDark,
    required this.setDarkMode,
    required super.child,
  });

  final bool isDark;
  final ValueChanged<bool> setDarkMode;

  static ECUThemeScope of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<ECUThemeScope>()!;
  }

  @override
  bool updateShouldNotify(ECUThemeScope oldWidget) =>
      isDark != oldWidget.isDark;
}
