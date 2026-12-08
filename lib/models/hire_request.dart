import 'user.dart';

/// Dedicated personal-hire request matching SmartWasteWebPortal's `hire_requests` schema.
class HireRequest {
  const HireRequest({
    required this.id,
    required this.requestCode,
    required this.userId,
    required this.requesterName,
    required this.requesterMobile,
    required this.requesterEmail,
    required this.requesterAddress,
    required this.title,
    required this.purpose,
    required this.workAddress,
    required this.status,
    required this.assignedWorkerId,
    required this.assignedByAdminId,
    required this.assignedAt,
    required this.completedAt,
    required this.createdAt,
    required this.updatedAt,
    required this.assignedWorker,
    this.scheduledFor,
    this.scheduledSlot,
  });

  final int id;
  final String requestCode;
  final int userId;
  final String requesterName;
  final String requesterMobile;
  final String requesterEmail;
  final String requesterAddress;
  final String? title;
  final String purpose;
  final String workAddress;
  final String status;
  final int? assignedWorkerId;
  final int? assignedByAdminId;
  final String? assignedAt;
  final String? completedAt;
  final String? scheduledFor;
  final String? scheduledSlot;
  final String createdAt;
  final String updatedAt;
  final User? assignedWorker;

  factory HireRequest.fromJson(Map<String, dynamic> json) {
    return HireRequest(
      id: (json['id'] as num?)?.toInt() ?? 0,
      requestCode: (json['requestCode'] as String?) ?? '',
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      requesterName: (json['requesterName'] as String?) ?? '',
      requesterMobile: (json['requesterMobile'] as String?) ?? '',
      requesterEmail: (json['requesterEmail'] as String?) ?? '',
      requesterAddress: (json['requesterAddress'] as String?) ?? '',
      title: json['title'] as String?,
      purpose: (json['purpose'] as String?) ?? '',
      workAddress: (json['workAddress'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'pending',
      assignedWorkerId: (json['assignedWorkerId'] as num?)?.toInt(),
      assignedByAdminId: (json['assignedByAdminId'] as num?)?.toInt(),
      assignedAt: json['assignedAt'] as String?,
      completedAt: json['completedAt'] as String?,
      scheduledFor: json['scheduledFor'] as String?,
      scheduledSlot: json['scheduledSlot'] as String?,
      createdAt: (json['createdAt'] as String?) ?? '',
      updatedAt: (json['updatedAt'] as String?) ?? '',
      assignedWorker: json['assignedWorker'] is Map
          ? User.fromJson((json['assignedWorker'] as Map).cast<String, dynamic>())
          : null,
    );
  }
}
