import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../features/auth/auth_controller.dart';
import 'app_flavor.dart';
import 'app_scroll_behavior.dart';
import 'app_router.dart';
import 'app_theme.dart';
import 'theme_controller.dart';

class SmartWasteApp extends StatefulWidget {
  const SmartWasteApp({super.key});

  @override
  State<SmartWasteApp> createState() => _SmartWasteAppState();
}

class _SmartWasteAppState extends State<SmartWasteApp> {
  late final AppRouter _appRouter;

  @override
  void initState() {
    super.initState();
    final authController = context.read<AuthController>();
    _appRouter = AppRouter(authController: authController);
  }

  @override
  Widget build(BuildContext context) {
    final themeController = context.watch<ThemeController>();

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: AppFlavorConfig.appTitle,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeController.mode,
      scrollBehavior: const AppScrollBehavior(),
      routerConfig: _appRouter.router,
    );
  }
}
