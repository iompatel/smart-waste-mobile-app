class AdminActivity {
  const AdminActivity({
    required this.id,
    required this.adminId,
    required this.adminName,
    required this.sessionLabel,
    required this.action,
    required this.targetType,
    required this.targetId,
    required this.summary,
    required this.createdAt,
  });

  final int id;
  final int adminId;
  final String adminName;
  final String? sessionLabel;
  final String action;
  final String? targetType;
  final int? targetId;
  final String summary;
  final String createdAt;

  factory AdminActivity.fromJson(Map<String, dynamic> json) {
    return AdminActivity(
      id: (json['id'] as num).toInt(),
      adminId: (json['adminId'] as num?)?.toInt() ?? 0,
      adminName: (json['adminName'] as String?) ?? '',
      sessionLabel: json['sessionLabel'] as String?,
      action: (json['action'] as String?) ?? '',
      targetType: json['targetType'] as String?,
      targetId: (json['targetId'] as num?)?.toInt(),
      summary: (json['summary'] as String?) ?? '',
      createdAt: (json['createdAt'] as String?) ?? '',
    );
  }
}

