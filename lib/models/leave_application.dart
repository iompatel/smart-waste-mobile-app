import 'user.dart';

/// Leave application submitted by a worker and reviewed by an admin.
class LeaveApplication {
  const LeaveApplication({
    required this.id,
    required this.workerId,
    required this.startDate,
    required this.endDate,
    required this.reason,
    required this.leaveType,
    required this.status,
    required this.createdAt,
    this.rejectionReason,
    this.reviewedBy,
    this.reviewedAt,
    this.worker,
  });

  final int id;
  final int workerId;
  final String startDate;
  final String endDate;
  final String reason;
  final String leaveType;
  final String status;
  final String? rejectionReason;
  final int? reviewedBy;
  final String? reviewedAt;
  final String createdAt;
  final User? worker;

  static const validTypes = [
    'Personal',
    'Sick Leave',
    'Casual Leave',
    'Emergency',
    'Annual',
  ];

  factory LeaveApplication.fromJson(Map<String, dynamic> json) {
    return LeaveApplication(
      id: (json['id'] as num?)?.toInt() ?? 0,
      workerId: (json['workerId'] as num?)?.toInt() ?? 0,
      startDate: (json['startDate'] as String?) ?? '',
      endDate: (json['endDate'] as String?) ?? '',
      reason: (json['reason'] as String?) ?? '',
      leaveType: (json['leaveType'] as String?) ?? 'Personal',
      status: (json['status'] as String?) ?? 'pending',
      rejectionReason: json['rejectionReason'] as String?,
      reviewedBy: (json['reviewedBy'] as num?)?.toInt(),
      reviewedAt: json['reviewedAt'] as String?,
      createdAt: (json['createdAt'] as String?) ?? '',
      worker: json['worker'] is Map
          ? User.fromJson((json['worker'] as Map).cast<String, dynamic>())
          : null,
    );
  }
}
