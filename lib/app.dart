import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/database/database_providers.dart';
import 'core/theme/app_theme.dart';
import 'features/shell/app_shell.dart';

class CognitiveStorageApp extends ConsumerWidget {
  const CognitiveStorageApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp(
      title: 'Cognitive Storage · 认知存储',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const AppleScrollBehavior(),
      theme: AppTheme.lightTheme(),
      darkTheme: AppTheme.darkTheme(),
      highContrastTheme: AppTheme.highContrastLightTheme(),
      highContrastDarkTheme: AppTheme.highContrastDarkTheme(),
      themeMode: themeMode,
      home: const AppShell(),
    );
  }
}
