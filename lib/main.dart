import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app/app.dart';
import 'app/app_theme.dart';
import 'app/theme_controller.dart';
import 'core/config.dart';
import 'core/storage/app_storage.dart';
import 'features/auth/auth_controller.dart';
import 'features/splash/splash_screen.dart';
import 'services/api_client.dart';
import 'services/auth_api.dart';
import 'services/local/local_api_router.dart';
import 'services/local/local_database.dart';
import 'services/portal_api.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _Bootstrapper());
}

class _Bootstrapper extends StatefulWidget {
  const _Bootstrapper();

  @override
  State<_Bootstrapper> createState() => _BootstrapperState();
}

class _BootstrapperState extends State<_Bootstrapper> {
  late final Future<_BootstrapResult> _future = _bootstrap();
  LocalDatabase? _localDatabase;

  @override
  void dispose() {
    final localDatabase = _localDatabase;
    if (localDatabase != null) {
      unawaited(localDatabase.close());
    }
    super.dispose();
  }

  Future<_BootstrapResult> _bootstrap() async {
    final storage = await AppStorage.create();
    final themeController = ThemeController(storage: storage);
    await themeController.restore();

    LocalApiRouter? localApiRouter;
    if (AppConfig.useLocalBackend) {
      _localDatabase = await LocalDatabase.open();
      localApiRouter = LocalApiRouter(database: _localDatabase!);
    }

    final apiClient = ApiClient(storage: storage, localApiRouter: localApiRouter);
    final authApi = AuthApi(api: apiClient);
    final portalApi = PortalApi(api: apiClient);
    final authController = AuthController(storage: storage, authApi: authApi);
    await authController.restoreSession();

    return _BootstrapResult(
      storage: storage,
      themeController: themeController,
      apiClient: apiClient,
      authApi: authApi,
      portalApi: portalApi,
      authController: authController,
      localDatabase: _localDatabase,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_BootstrapResult>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            home: const SplashScreen(),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          final message = snapshot.error?.toString() ?? 'Unknown startup error.';
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            home: Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(message, textAlign: TextAlign.center),
                ),
              ),
            ),
          );
        }

        final result = snapshot.data!;
        return MultiProvider(
          providers: [
            Provider.value(value: result.storage),
            ChangeNotifierProvider.value(value: result.themeController),
            Provider<LocalDatabase?>.value(value: result.localDatabase),
            Provider.value(value: result.apiClient),
            Provider.value(value: result.authApi),
            Provider.value(value: result.portalApi),
            ChangeNotifierProvider.value(value: result.authController),
          ],
          child: const SmartWasteApp(),
        );
      },
    );
  }
}

class _BootstrapResult {
  const _BootstrapResult({
    required this.storage,
    required this.themeController,
    required this.apiClient,
    required this.authApi,
    required this.portalApi,
    required this.authController,
    required this.localDatabase,
  });

  final AppStorage storage;
  final ThemeController themeController;
  final ApiClient apiClient;
  final AuthApi authApi;
  final PortalApi portalApi;
  final AuthController authController;
  final LocalDatabase? localDatabase;
}
