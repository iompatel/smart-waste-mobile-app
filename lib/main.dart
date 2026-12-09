import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app/app.dart';
import 'app/app_flavor.dart';
import 'app/app_theme.dart';
import 'app/theme_controller.dart';
import 'core/config.dart';
import 'core/services/device_location_service.dart';
import 'core/storage/app_storage.dart';
import 'features/auth/auth_controller.dart';
import 'features/splash/splash_screen.dart';
import 'features/worker/worker_duty_controller.dart';
import 'services/api_client.dart';
import 'services/auth_api.dart';
import 'services/local/local_api_router.dart';
import 'services/local/local_database.dart';
import 'services/portal_api.dart';

void main() => runSmartWasteApp(AppFlavor.citizen);

void runSmartWasteApp(AppFlavor flavor) {
  WidgetsFlutterBinding.ensureInitialized();
  AppFlavorConfig.setCurrent(flavor);
  runApp(_Bootstrapper(key: ValueKey(flavor.name)));
}

class _Bootstrapper extends StatefulWidget {
  const _Bootstrapper({super.key});

  @override
  State<_Bootstrapper> createState() => _BootstrapperState();
}

class _BootstrapperState extends State<_Bootstrapper> {
  late final Future<_BootstrapResult> _future = _bootstrap();
  LocalDatabase? _localDatabase;
  WorkerDutyController? _dutyController;

  @override
  void dispose() {
    _dutyController?.dispose();
    final localDatabase = _localDatabase;
    if (localDatabase != null) {
      unawaited(localDatabase.close());
    }
    super.dispose();
  }

  Future<_BootstrapResult> _bootstrap() async {
    final storage = await AppStorage.create();
    AppConfig.setRuntimeOverrides(
      apiBaseUrl: storage.getApiBaseOverride(),
      adminApiBaseUrl: storage.getAdminApiBaseOverride(),
    );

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
    final locationService = DeviceLocationService();
    final authController = AuthController(
      storage: storage,
      authApi: authApi,
      portalApi: portalApi,
    );
    await authController.restoreSession();

    final workerDutyController = WorkerDutyController(
      portalApi: portalApi,
      storage: storage,
      locationService: locationService,
    );
    _dutyController = workerDutyController;
    await workerDutyController.syncFromUser(authController);

    // Warm Firebase, Render service, and /me without blocking initial frame.
    unawaited(authController.warmFirebase());
    unawaited(portalApi.wakeService(admin: AppFlavorConfig.isAdmin || authController.isAdmin));
    unawaited(authController.validateSessionInBackground().then((_) {
      return workerDutyController.syncFromUser(authController);
    }));

    return _BootstrapResult(
      storage: storage,
      themeController: themeController,
      apiClient: apiClient,
      authApi: authApi,
      portalApi: portalApi,
      locationService: locationService,
      authController: authController,
      workerDutyController: workerDutyController,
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
            Provider.value(value: result.locationService),
            ChangeNotifierProvider.value(value: result.authController),
            ChangeNotifierProvider.value(value: result.workerDutyController),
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
    required this.locationService,
    required this.authController,
    required this.workerDutyController,
    required this.localDatabase,
  });

  final AppStorage storage;
  final ThemeController themeController;
  final ApiClient apiClient;
  final AuthApi authApi;
  final PortalApi portalApi;
  final DeviceLocationService locationService;
  final AuthController authController;
  final WorkerDutyController workerDutyController;
  final LocalDatabase? localDatabase;
}
