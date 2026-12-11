import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smart_waste_mobile/app/app_flavor.dart';
import 'package:smart_waste_mobile/app/app_theme.dart';
import 'package:smart_waste_mobile/core/config.dart';
import 'package:smart_waste_mobile/core/services/device_location_service.dart';
import 'package:smart_waste_mobile/core/storage/app_storage.dart';
import 'package:smart_waste_mobile/features/auth/auth_controller.dart';
import 'package:smart_waste_mobile/features/auth/login_screen.dart';
import 'package:smart_waste_mobile/features/worker/worker_duty_controller.dart';
import 'package:smart_waste_mobile/models/address_suggestion.dart';
import 'package:smart_waste_mobile/models/leave_application.dart';
import 'package:smart_waste_mobile/models/ticket.dart';
import 'package:smart_waste_mobile/models/ticket_tracking.dart';
import 'package:smart_waste_mobile/models/user.dart';
import 'package:smart_waste_mobile/models/worker_location.dart';
import 'package:smart_waste_mobile/services/api_client.dart';
import 'package:smart_waste_mobile/services/api_exception.dart';
import 'package:smart_waste_mobile/services/auth_api.dart';
import 'package:smart_waste_mobile/services/portal_api.dart';

void main() {
  test('AppConfig defaults to live SmartWasteWebPortal backends', () {
    expect(AppConfig.apiBaseUrl, AppConfig.defaultProductionApiUrl);
    expect(AppConfig.adminApiBaseUrl, AppConfig.defaultAdminApiUrl);
    expect(
      AppConfig.wakeUrlFor(AppConfig.defaultAdminApiUrl),
      AppConfig.defaultAdminWakeUrl,
    );
  });

  test('AppConfig.resolveHttpsUrl trims slashes and rejects malformed endpoints', () {
    expect(
      AppConfig.resolveHttpsUrl('https://staging.example.com/api///', 'fallback'),
      'https://staging.example.com/api',
    );
    expect(AppConfig.resolveHttpsUrl('not a url', 'fallback'), 'fallback');
    expect(AppConfig.resolveHttpsUrl('', 'fallback'), 'fallback');
  });

  test('Portal models deserialize extended SmartWasteWebPortal fields', () {
    final user = User.fromJson({
      'id': 7,
      'firstName': 'Aarav',
      'lastName': 'Patel',
      'gender': 'Male',
      'mobile': '9876543210',
      'email': 'worker7@city.gov',
      'role': 'worker',
      'address': 'Zone B',
      'workerOnline': true,
      'workerSkills': ['Plastic', 'E-Waste'],
      'ratingAverage': 4.8,
      'ratingCount': 12,
      'createdAt': '2026-01-01T00:00:00Z',
      'updatedAt': '2026-01-02T00:00:00Z',
    });
    expect(user.fullName, 'Aarav Patel');
    expect(user.workerSkills, contains('E-Waste'));
    expect(user.ratingAverage, 4.8);

    final ticket = Ticket.fromJson({
      'id': 42,
      'ticketCode': 'SWM-000042',
      'userId': 9,
      'workerId': 7,
      'wasteType': 'Plastic',
      'description': 'Overflowing bin',
      'locationAddress': '12 Civic Center',
      'locationLatitude': 23.0225,
      'locationLongitude': 72.5714,
      'status': 'in_progress',
      'priority': 'high',
      'completionCode': '482910',
      'slaOverdue': false,
      'scheduledFor': '2026-12-10T00:00:00Z',
      'scheduledSlot': '07:00 - 10:00',
      'statusHistory': [
        {'status': 'in_progress', 'note': 'Collection started', 'createdAt': '2026-12-08T10:00:00Z'},
      ],
      'createdAt': '2026-12-08T09:00:00Z',
      'updatedAt': '2026-12-08T10:00:00Z',
    });
    expect(ticket.ticketCode, 'SWM-000042');
    expect(ticket.completionCode, '482910');
    expect(ticket.hasCoordinates, isTrue);
    expect(ticket.statusHistory.length, 1);

    final tracking = TicketTrackingSnapshot.fromJson({
      'available': true,
      'latitude': 23.0229,
      'longitude': 72.5714,
      'distanceMeters': 310,
      'nearby': true,
    });
    expect(tracking.available, isTrue);
    expect(tracking.nearby, isTrue);
    expect(tracking.estimatedEtaMinutes, 1);

    final suggestion = AddressSuggestion.fromJson({
      'label': 'Navrangpura, Ahmedabad, Gujarat',
      'latitude': 23.037,
      'longitude': 72.561,
    });
    expect(suggestion.label, contains('Navrangpura'));

    final leave = LeaveApplication.fromJson({
      'id': 5,
      'workerId': 7,
      'startDate': '2026-12-15',
      'endDate': '2026-12-16',
      'leaveType': 'Sick Leave',
      'reason': 'Medical recovery',
      'status': 'approved',
      'createdAt': '2026-12-08T09:00:00Z',
    });
    expect(leave.status, 'approved');

    final fleet = WorkerLocationSnapshot.fromJson({
      'updatedAt': '2026-12-08T10:00:00Z',
      'workers': [
        {
          'workerId': 7,
          'firstName': 'Aarav',
          'lastName': 'Patel',
          'email': 'worker7@city.gov',
          'workerOnline': true,
          'location': {'latitude': 23.02, 'longitude': 72.57, 'accuracy': 8},
          'activeTickets': [
            {'id': 42, 'ticketCode': 'SWM-000042', 'status': 'in_progress', 'locationAddress': '12 Civic Center'},
          ],
        },
      ],
    });
    expect(fleet.workers.single.activeTickets.single.ticketCode, 'SWM-000042');
  });

  testWidgets('LoginScreen renders dedicated branded UI per app flavor', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await AppStorage.create();
    final api = ApiClient(storage: storage);
    final authApi = AuthApi(api: api);
    final portalApi = PortalApi(api: api);
    final auth = AuthController(storage: storage, authApi: authApi, portalApi: portalApi);
    final duty = WorkerDutyController(
      portalApi: portalApi,
      storage: storage,
      locationService: DeviceLocationService(),
    );

    Widget buildHost() => MultiProvider(
          key: ValueKey('host-${AppFlavorConfig.current.name}'),
          providers: [
            Provider.value(value: storage),
            Provider.value(value: portalApi),
            ChangeNotifierProvider.value(value: auth),
            ChangeNotifierProvider.value(value: duty),
          ],
          child: MaterialApp(
            key: ValueKey('app-${AppFlavorConfig.current.name}'),
            theme: AppTheme.light,
            home: const LoginScreen(),
          ),
        );

    // 1. Citizen App Flavor
    AppFlavorConfig.setCurrent(AppFlavor.citizen);
    expect(AppFlavorConfig.packageId, 'com.example.smart_waste_mobile');
    expect(AppFlavorConfig.expectedRole, 'user');
    await tester.pumpWidget(buildHost());
    await tester.pumpAndSettle();
    expect(find.text('SmartWaste Citizen'), findsOneWidget);
    expect(find.text('Citizen Sign In'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Create Citizen Account'), findsOneWidget);
    expect(find.text('Worker Field Login'), findsNothing);

    // 2. Worker App Flavor
    AppFlavorConfig.setCurrent(AppFlavor.worker);
    expect(AppFlavorConfig.packageId, 'com.example.smart_waste_worker');
    expect(AppFlavorConfig.expectedRole, 'worker');
    await tester.pumpWidget(buildHost());
    await tester.pumpAndSettle();
    expect(find.text('SmartWaste Worker'), findsOneWidget);
    expect(find.text('Worker Field Login'), findsOneWidget);
    expect(find.text('Sign In to Field Cockpit'), findsOneWidget);
    expect(find.text('Continue with Google'), findsNothing);

    // 3. Admin App Flavor
    AppFlavorConfig.setCurrent(AppFlavor.admin);
    expect(AppFlavorConfig.packageId, 'com.example.smart_waste_admin');
    expect(AppFlavorConfig.expectedRole, 'admin');
    await tester.pumpWidget(buildHost());
    await tester.pumpAndSettle();
    expect(find.text('SmartWaste Admin'), findsOneWidget);
    expect(find.text('Admin Command Sign In'), findsOneWidget);
    expect(find.text('Open City Command'), findsOneWidget);
    expect(find.text('Create Citizen Account'), findsNothing);

    AppFlavorConfig.setCurrent(AppFlavor.citizen);
    duty.dispose();
  });

  test('Admin gateway 401 challenge, default admin Basic user, and cookie/CSRF flow', () async {
    SharedPreferences.setMockInitialValues({});
    AppFlavorConfig.setCurrent(AppFlavor.admin);
    final storage = await AppStorage.create();

    String? capturedBasicAuth;
    String? capturedFollowupCookie;
    String? capturedFollowupCsrf;

    final client = MockClient((request) async {
      if (request.url.path == '/api/auth/admin-login') {
        final authHeader = request.headers['Authorization'];
        if (authHeader == null || !authHeader.startsWith('Basic ')) {
          return http.Response(
            'Authentication required',
            401,
            headers: {
              'www-authenticate': 'Basic realm="SmartWaste Admin", charset="UTF-8"',
              'content-type': 'text/plain;charset=UTF-8',
            },
          );
        }
        capturedBasicAuth = authHeader;
        return http.Response(
          jsonEncode({
            'csrfToken': 'csrf-token-123',
            'user': {
              'id': 1,
              'firstName': 'City',
              'lastName': 'Admin',
              'gender': 'Other',
              'mobile': '9999999999',
              'email': 'admin@city.gov',
              'role': 'admin',
              'address': 'HQ',
            },
          }),
          200,
          headers: {
            'set-cookie': '__Host-swms_admin_session=sess-abc; Path=/; HttpOnly; Secure',
            'content-type': 'application/json',
          },
        );
      }
      if (request.url.path == '/api/dashboard/summary') {
        capturedFollowupCookie = request.headers['Cookie'];
        capturedFollowupCsrf = request.headers['X-Admin-CSRF'];
        return http.Response(jsonEncode({'totalTickets': 5}), 200);
      }
      return http.Response('Not Found', 404);
    });

    final api = ApiClient(storage: storage, client: client);
    final authApi = AuthApi(api: api);
    final portalApi = PortalApi(api: api);
    final auth = AuthController(storage: storage, authApi: authApi, portalApi: portalApi);

    await expectLater(
      () => auth.adminLogin(email: 'admin@city.gov', password: 'secret'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 401)
            .having((e) => e.code, 'code', 'GATEWAY_AUTH_REQUIRED'),
      ),
    );

    await auth.adminLogin(
      email: 'admin@city.gov',
      password: 'secret',
      gatewayUsername: '',
      gatewayPassword: 'gw-password',
    );
    expect(capturedBasicAuth, 'Basic ${base64Encode(utf8.encode('admin:gw-password'))}');
    expect(auth.isAuthenticated, isTrue);
    expect(auth.isAdmin, isTrue);

    final summary = await portalApi.getSummary();
    expect(summary.totalTickets, 5);
    expect(capturedFollowupCookie, '__Host-swms_admin_session=sess-abc');
    expect(capturedFollowupCsrf, 'csrf-token-123');
    AppFlavorConfig.setCurrent(AppFlavor.citizen);
  });
}
