import 'dart:typed_data';

import '../models/account_activity.dart';
import '../models/address_suggestion.dart';
import '../models/admin_activity.dart';
import '../models/app_notification.dart';
import '../models/dashboard_summary.dart';
import '../models/hire_request.dart';
import '../models/leave_application.dart';
import '../models/ticket.dart';
import '../models/ticket_message.dart';
import '../models/ticket_review.dart';
import '../models/ticket_tracking.dart';
import '../models/user.dart';
import '../models/worker_location.dart';
import 'api_client.dart';

/// Portal API facade matching every Citizen, Worker, and Admin endpoint in SmartWasteWebPortal.
class PortalApi {
  PortalApi({required ApiClient api}) : _api = api;

  final ApiClient _api;

  Future<void> wakeService({bool admin = false}) => _api.wakeService(admin: admin);

  Future<DashboardSummary> getSummary() async {
    final data = await _api.getJson('/dashboard/summary', forceAdmin: true);
    return DashboardSummary.fromJson(data);
  }

  Future<User> getMe() async {
    final data = await _api.getJson('/me');
    return User.fromJson(data);
  }

  Future<User> updateMe(Map<String, dynamic> payload) async {
    final data = await _api.putJson('/me', payload);
    return User.fromJson(data);
  }

  Future<void> deleteMyAccount() async {
    await _api.deleteJson('/me');
  }

  // --- Geocoding / Address Search ---

  Future<List<AddressSuggestion>> searchLocations(String query) async {
    final clean = query.trim();
    if (clean.length < 3) return const [];
    final encoded = Uri.encodeQueryComponent(clean);
    final list = await _api.getJsonList('/locations/search?q=$encoded');
    return list
        .whereType<Map>()
        .map((item) => AddressSuggestion.fromJson(item.cast<String, dynamic>()))
        .toList();
  }

  // --- Users (Admin) ---

  Future<List<User>> getUsers({String? role}) async {
    final suffix = (role != null && role.isNotEmpty) ? '?role=$role' : '';
    final list = await _api.getJsonList('/users$suffix', forceAdmin: true);
    return list
        .whereType<Map>()
        .map((item) => User.fromJson(item.cast<String, dynamic>()))
        .toList();
  }

  Future<User> createUser(Map<String, dynamic> payload) async {
    final data = await _api.postJson('/users', payload, forceAdmin: true);
    return User.fromJson(data);
  }

  Future<User> updateUser(int userId, Map<String, dynamic> payload) async {
    final data = await _api.putJson('/users/$userId', payload, forceAdmin: true);
    return User.fromJson(data);
  }

  Future<void> deleteUser(int userId) async {
    await _api.deleteJson('/users/$userId', forceAdmin: true);
  }

  // --- Tickets & Tracking ---

  Future<List<Ticket>> getTickets({bool includeMedia = true}) async {
    final query = includeMedia ? '?includeMedia=true' : '';
    final list = await _api.getJsonList('/tickets$query');
    return list
        .whereType<Map>()
        .map((item) => Ticket.fromJson(item.cast<String, dynamic>()))
        .toList();
  }

  Future<Ticket> getTicket(int ticketId) async {
    final data = await _api.getJson('/tickets/$ticketId');
    return Ticket.fromJson(data);
  }

  Future<Ticket> createTicket(Map<String, dynamic> payload) async {
    final data = await _api.postJson('/tickets', payload);
    return Ticket.fromJson(data);
  }

  Future<Ticket> updateTicket(int ticketId, Map<String, dynamic> payload) async {
    final data = await _api.putJson('/tickets/$ticketId', payload);
    return Ticket.fromJson(data);
  }

  Future<Ticket> assignTicket({required int ticketId, required int workerId}) async {
    final data = await _api.putJson(
      '/tickets/$ticketId/assign',
      {'workerId': workerId},
      forceAdmin: true,
    );
    return Ticket.fromJson(data);
  }

  Future<Ticket> updateTicketStatus({
    required int ticketId,
    required String status,
    String? completionCode,
    String? completionMediaData,
    String? reason,
  }) async {
    final body = <String, dynamic>{'status': status};
    if (completionCode != null) body['completionCode'] = completionCode.trim();
    if (completionMediaData != null) body['completionMediaData'] = completionMediaData;
    if (reason != null && reason.trim().isNotEmpty) body['reason'] = reason.trim();
    final data = await _api.putJson('/tickets/$ticketId/status', body);
    return Ticket.fromJson(data);
  }

  Future<Ticket> cancelTicket({required int ticketId, String? reason}) async {
    final data = await _api.putJson(
      '/tickets/$ticketId/cancel',
      {if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim()},
    );
    return Ticket.fromJson(data);
  }

  Future<void> deleteTicket(int ticketId) async {
    await _api.deleteJson('/tickets/$ticketId');
  }

  Future<TicketTrackingSnapshot> getTicketWorkerLocation(int ticketId) async {
    final data = await _api.getJson('/tickets/$ticketId/worker-location');
    return TicketTrackingSnapshot.fromJson(data);
  }

  Future<List<TicketMessage>> getTicketMessages(int ticketId) async {
    final list = await _api.getJsonList('/tickets/$ticketId/messages');
    return list
        .whereType<Map>()
        .map((item) => TicketMessage.fromJson(item.cast<String, dynamic>()))
        .toList();
  }

  Future<TicketMessage> sendTicketMessage({
    required int ticketId,
    required String message,
  }) async {
    final data = await _api.postJson('/tickets/$ticketId/messages', {'message': message.trim()});
    return TicketMessage.fromJson(data);
  }

  Future<TicketReview> submitTicketReview({
    required int ticketId,
    required int rating,
    String? comment,
  }) async {
    final data = await _api.postJson(
      '/tickets/$ticketId/review',
      {'rating': rating, 'comment': (comment ?? '').trim()},
    );
    return TicketReview.fromJson(data);
  }

  Future<WorkerReviewsSummary> getWorkerReviews(int workerId) async {
    final data = await _api.getJson('/workers/$workerId/reviews');
    return WorkerReviewsSummary.fromJson(data);
  }

  // --- Worker Availability & Telemetry ---

  Future<User> setWorkerAvailability({required bool online}) async {
    final data = await _api.putJson('/workers/me/availability', {'online': online});
    final userRaw = data['user'];
    if (userRaw is Map) {
      return User.fromJson(userRaw.cast<String, dynamic>());
    }
    return User.fromJson(data);
  }

  Future<void> sendWorkerHeartbeat() async {
    await _api.postJson('/workers/me/heartbeat', const <String, dynamic>{});
  }

  Future<void> updateWorkerLocation({
    required double latitude,
    required double longitude,
    required double accuracy,
    double? heading,
    double? speed,
    String? sampledAt,
  }) async {
    await _api.putJson('/workers/me/location', {
      'latitude': latitude,
      'longitude': longitude,
      'accuracy': accuracy,
      if (heading != null) 'heading': heading,
      if (speed != null) 'speed': speed,
      if (sampledAt != null) 'sampledAt': sampledAt,
    });
  }

  // --- Leaves ---

  Future<List<LeaveApplication>> getWorkerLeaves() async {
    final list = await _api.getJsonList('/worker/leaves');
    return list
        .whereType<Map>()
        .map((item) => LeaveApplication.fromJson(item.cast<String, dynamic>()))
        .toList();
  }

  Future<LeaveApplication> applyLeave({
    required String startDate,
    required String endDate,
    required String leaveType,
    required String reason,
  }) async {
    final data = await _api.postJson('/worker/leaves', {
      'startDate': startDate,
      'endDate': endDate,
      'leaveType': leaveType,
      'reason': reason.trim(),
    });
    return LeaveApplication.fromJson(data);
  }

  Future<List<LeaveApplication>> getAdminLeaves({String? status}) async {
    final suffix = (status != null && status.isNotEmpty) ? '?status=$status' : '';
    final list = await _api.getJsonList('/admin/leaves$suffix', forceAdmin: true);
    return list
        .whereType<Map>()
        .map((item) => LeaveApplication.fromJson(item.cast<String, dynamic>()))
        .toList();
  }

  Future<LeaveApplication> reviewAdminLeave({
    required int leaveId,
    required String status,
    String? rejectionReason,
  }) async {
    final data = await _api.putJson(
      '/admin/leaves/$leaveId/status',
      {
        'status': status,
        if (rejectionReason != null && rejectionReason.trim().isNotEmpty)
          'rejectionReason': rejectionReason.trim(),
      },
      forceAdmin: true,
    );
    return LeaveApplication.fromJson(data);
  }

  Future<List<int>> getWorkersOnLeave() async {
    final list = await _api.getJsonList('/admin/workers/on-leave', forceAdmin: true);
    return list.whereType<num>().map((e) => e.toInt()).toList();
  }

  // --- Hire Requests ---

  Future<List<HireRequest>> getHireRequests() async {
    final list = await _api.getJsonList('/hire-requests');
    return list
        .whereType<Map>()
        .map((item) => HireRequest.fromJson(item.cast<String, dynamic>()))
        .toList();
  }

  Future<HireRequest> createHireRequest({
    required String title,
    required String purpose,
    required String workAddress,
    String? scheduledFor,
    String? scheduledSlot,
  }) async {
    final data = await _api.postJson('/hire-requests', {
      'title': title.trim(),
      'purpose': purpose.trim(),
      'workAddress': workAddress.trim(),
      if (scheduledFor != null && scheduledFor.isNotEmpty) 'scheduledFor': scheduledFor,
      if (scheduledSlot != null && scheduledSlot.isNotEmpty) 'scheduledSlot': scheduledSlot,
    });
    return HireRequest.fromJson(data);
  }

  Future<HireRequest> assignHireRequest({
    required int requestId,
    required int workerId,
  }) async {
    final data = await _api.putJson(
      '/hire-requests/$requestId/assign',
      {'workerId': workerId},
      forceAdmin: true,
    );
    return HireRequest.fromJson(data);
  }

  Future<HireRequest> completeHireRequest({required int requestId}) async {
    final data = await _api.putJson('/hire-requests/$requestId/complete', const <String, dynamic>{});
    return HireRequest.fromJson(data);
  }

  Future<void> deleteHireRequest({required int requestId}) async {
    await _api.deleteJson('/hire-requests/$requestId');
  }

  // --- Notifications ---

  Future<List<AppNotification>> getNotifications() async {
    final list = await _api.getJsonList('/notifications');
    return list
        .whereType<Map>()
        .map((item) => AppNotification.fromJson(item.cast<String, dynamic>()))
        .toList();
  }

  Future<AppNotification> markNotificationRead({required int notificationId}) async {
    final data = await _api.putJson('/notifications/$notificationId/read', const <String, dynamic>{});
    return AppNotification.fromJson(data);
  }

  Future<int> markAllNotificationsRead() async {
    final data = await _api.putJson('/notifications/read-all', const <String, dynamic>{});
    return (data['updated'] as num?)?.toInt() ?? 0;
  }

  Future<void> sendNotification({
    required String title,
    required String message,
    int? userId,
    String? targetRole,
  }) async {
    await _api.postJson(
      '/notifications',
      {
        'title': title.trim(),
        'message': message.trim(),
        if (userId != null) 'userId': userId,
        if (targetRole != null && targetRole.isNotEmpty) 'targetRole': targetRole,
      },
      forceAdmin: true,
    );
  }

  // --- Admin Telemetry, Audit & PDF Reports ---

  Future<List<AdminActivity>> getAdminActivities() async {
    final list = await _api.getJsonList('/admin-activities', forceAdmin: true);
    return list
        .whereType<Map>()
        .map((item) => AdminActivity.fromJson(item.cast<String, dynamic>()))
        .toList();
  }

  Future<ActivityPage> getActivity({
    String? role,
    int? actorId,
    String? action,
    String? from,
    String? to,
    int page = 1,
    int limit = 25,
  }) async {
    final params = <String, String>{
      'page': '$page',
      'limit': '$limit',
      if (role != null && role.isNotEmpty) 'role': role,
      if (actorId != null) 'actorId': '$actorId',
      if (action != null && action.isNotEmpty) 'action': action,
      if (from != null && from.isNotEmpty) 'from': from,
      if (to != null && to.isNotEmpty) 'to': to,
    };
    final qs = params.entries
        .map((e) => '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}')
        .join('&');
    final data = await _api.getJson('/activity?$qs', forceAdmin: true);
    return ActivityPage.fromJson(data);
  }

  Future<WorkerLocationSnapshot> getAdminWorkerLocations() async {
    final data = await _api.getJson('/admin/worker-locations', forceAdmin: true);
    return WorkerLocationSnapshot.fromJson(data);
  }

  Future<Uint8List> downloadReportPdf({
    required String role,
    String? from,
    String? to,
  }) async {
    final params = <String, String>{
      if (from != null && from.isNotEmpty) 'from': from,
      if (to != null && to.isNotEmpty) 'to': to,
    };
    final qs = params.isEmpty
        ? ''
        : '?${params.entries.map((e) => '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}').join('&')}';
    return _api.getBytes('/admin/reports/$role$qs', forceAdmin: true);
  }
}
