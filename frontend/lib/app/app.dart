import 'package:flutter/material.dart';

import '../features/auth/presentation/pages/login_page.dart';
import 'config/app_config.dart';
import 'theme/app_theme.dart';
import 'theme/theme_scope.dart';

/// Root application widget configuring theme, directionality, and initial route.
class ECUApp extends StatefulWidget {
  const ECUApp({super.key});

  @override
  State<ECUApp> createState() => _ECUAppState();
}

class _ECUAppState extends State<ECUApp> {
  bool _isDark = true;

  @override
  Widget build(BuildContext context) {
    return ECUThemeScope(
      isDark: _isDark,
      setDarkMode: (isDark) => setState(() => _isDark = isDark),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: AppConfig.appTitle,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.ltr, child: child!),
        home: const LoginPage(),
      ),
    );
  }
}
