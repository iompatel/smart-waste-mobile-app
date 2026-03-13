import '../models/admin_activity.dart';
import '../models/app_notification.dart';
import '../models/dashboard_summary.dart';
import '../models/hire_request.dart';
import '../models/ticket.dart';
import '../models/user.dart';
import 'api_client.dart';

class PortalApi {
  PortalApi({required ApiClient api}) : _api = api;

  final ApiClient _api;

  Future<DashboardSummary> getSummary() async {
    final json = await _api.getJson('/dashboard/summary');
    return DashboardSummary.fromJson(json);
  }

  Future<User> getMe() async {
    final json = await _api.getJson('/me');
    return User.fromJson(json);
  }

  Future<User> updateMe(Map<String, dynamic> payload) async {
    final json = await _api.putJson('/me', payload);
    return User.fromJson(json);
  }

  Future<void> deleteMyAccount() async {
    await _api.deleteJson('/me');
  }

  Future<List<User>> getUsers() async {
    final json = await _api.getJsonList('/users');
    return json.map((item) => User.fromJson((item as Map).cast<String, dynamic>())).toList();
  }

  Future<User> createUser(Map<String, dynamic> payload) async {
    final json = await _api.postJson('/users', payload);
    return User.fromJson(json);
  }

  Future<User> updateUser(int userId, Map<String, dynamic> payload) async {
    final json = await _api.putJson('/users/$userId', payload);
    return User.fromJson(json);
  }

  Future<void> deleteUser(int userId) async {
    await _api.deleteJson('/users/$userId');
  }

  Future<List<Ticket>> getTickets() async {
    final json = await _api.getJsonList('/tickets');
    return json.map((item) => Ticket.fromJson((item as Map).cast<String, dynamic>())).toList();
  }

  Future<Ticket> createTicket(Map<String, dynamic> payload) async {
    final json = await _api.postJson('/tickets', payload);
    return Ticket.fromJson(json);
  }

  Future<Ticket> updateTicket(int ticketId, Map<String, dynamic> payload) async {
    final json = await _api.putJson('/tickets/$ticketId', payload);
    return Ticket.fromJson(json);
  }

  Future<void> deleteTicket(int ticketId) async {
    await _api.deleteJson('/tickets/$ticketId');
  }

  Future<List<HireRequest>> getHireRequests() async {
    final json = await _api.getJsonList('/hire-requests');
    return json.map((item) => HireRequest.fromJson((item as Map).cast<String, dynamic>())).toList();
  }

  Future<HireRequest> createHireRequest({
    required String title,
    required String purpose,
    String? workAddress,
  }) async {
    final json = await _api.postJson('/hire-requests', {
      'title': title,
      'purpose': purpose,
      ...?(workAddress == null ? null : {'workAddress': workAddress}),
    });
    return HireRequest.fromJson(json);
  }

  Future<HireRequest> assignHireRequest({required int requestId, required int workerId}) async {
    final json = await _api.putJson('/hire-requests/$requestId/assign', {'workerId': workerId});
    return HireRequest.fromJson(json);
  }

  Future<HireRequest> completeHireRequest({required int requestId}) async {
    final json = await _api.putJson('/hire-requests/$requestId/complete', const {});
    return HireRequest.fromJson(json);
  }

  Future<void> deleteHireRequest({required int requestId}) async {
    await _api.deleteJson('/hire-requests/$requestId');
  }

  Future<List<AppNotification>> getNotifications() async {
    final json = await _api.getJsonList('/notifications');
    return json
        .map((item) => AppNotification.fromJson((item as Map).cast<String, dynamic>()))
        .toList();
  }

  Future<AppNotification> markNotificationRead({required int notificationId}) async {
    final json = await _api.putJson('/notifications/$notificationId/read', const {});
    return AppNotification.fromJson(json);
  }

  Future<int> markAllNotificationsRead() async {
    final json = await _api.putJson('/notifications/read-all', const {});
    return (json['updated'] as num?)?.toInt() ?? 0;
  }

  Future<void> sendNotification({
    required String title,
    required String message,
    int? userId,
  }) async {
    await _api.postJson('/notifications', {
      'title': title,
      'message': message,
      'userId': userId,
    });
  }

  Future<List<AdminActivity>> getAdminActivities() async {
    final json = await _api.getJsonList('/admin-activities');
    return json
        .map((item) => AdminActivity.fromJson((item as Map).cast<String, dynamic>()))
        .toList();
  }
}
