/// Operational audit activity record from `/api/activity`.
class AccountActivity {
  const AccountActivity({
    required this.id,
    required this.actorId,
    required this.actorRole,
    required this.actorName,
    required this.actorEmail,
    required this.action,
    required this.summary,
    required this.createdAt,
    this.targetType,
    this.targetId,
    this.details,
  });

  final int id;
  final int actorId;
  final String actorRole;
  final String actorName;
  final String actorEmail;
  final String action;
  final String? targetType;
  final int? targetId;
  final String summary;
  final Map<String, dynamic>? details;
  final String createdAt;

  factory AccountActivity.fromJson(Map<String, dynamic> json) {
    return AccountActivity(
      id: (json['id'] as num?)?.toInt() ?? 0,
      actorId: (json['actorId'] as num?)?.toInt() ?? 0,
      actorRole: (json['actorRole'] as String?) ?? 'user',
      actorName: (json['actorName'] as String?) ?? '',
      actorEmail: (json['actorEmail'] as String?) ?? '',
      action: (json['action'] as String?) ?? '',
      targetType: json['targetType'] as String?,
      targetId: (json['targetId'] as num?)?.toInt(),
      summary: (json['summary'] as String?) ?? '',
      details: json['details'] is Map ? (json['details'] as Map).cast<String, dynamic>() : null,
      createdAt: (json['createdAt'] as String?) ?? '',
    );
  }
}

class ActivityPage {
  const ActivityPage({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
  });

  final List<AccountActivity> items;
  final int total;
  final int page;
  final int limit;

  factory ActivityPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return ActivityPage(
      items: rawItems is List
          ? rawItems
              .whereType<Map>()
              .map((item) => AccountActivity.fromJson(item.cast<String, dynamic>()))
              .toList()
          : const [],
      total: (json['total'] as num?)?.toInt() ?? 0,
      page: (json['page'] as num?)?.toInt() ?? 1,
      limit: (json['limit'] as num?)?.toInt() ?? 25,
    );
  }
}
