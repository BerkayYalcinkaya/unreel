import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import 'auth_wrapper.dart';

class UnreelApp extends StatelessWidget {
  const UnreelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Unreel',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      theme: AppTheme.night,
      darkTheme: AppTheme.night,
      home: const AuthWrapper(),
    );
  }
}
