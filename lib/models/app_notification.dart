class AppNotification {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.read,
    required this.createdAt,
  });

  final int id;
  final int? userId;
  final String title;
  final String message;
  final bool read;
  final String createdAt;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: (json['id'] as num).toInt(),
      userId: (json['userId'] as num?)?.toInt(),
      title: (json['title'] as String?) ?? '',
      message: (json['message'] as String?) ?? '',
      read: (json['read'] as bool?) ?? false,
      createdAt: (json['createdAt'] as String?) ?? '',
    );
  }
}

