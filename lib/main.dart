import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';
import 'theme/theme_provider.dart';

import 'core/services/db_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DBService.init();
  runApp(
    const ProviderScope(
      child: WeebPlayerApp(),
    ),
  );
}

class WeebPlayerApp extends ConsumerWidget {
  const WeebPlayerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentColor = ref.watch(themeProvider);
    
    return MaterialApp.router(
      title: 'WeebPlayer',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.getDarkTheme(currentColor),
      routerConfig: appRouter,
    );
  }
}

