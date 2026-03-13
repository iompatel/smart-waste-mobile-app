class Ticket {
  const Ticket({
    required this.id,
    required this.ticketCode,
    required this.userId,
    required this.workerId,
    required this.wasteType,
    required this.description,
    required this.mediaData,
    required this.locationAddress,
    required this.status,
    required this.priority,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String ticketCode;
  final int userId;
  final int? workerId;
  final String wasteType;
  final String description;
  final String? mediaData;
  final String locationAddress;
  final String status;
  final String priority;
  final String createdAt;
  final String updatedAt;

  factory Ticket.fromJson(Map<String, dynamic> json) {
    return Ticket(
      id: (json['id'] as num).toInt(),
      ticketCode: (json['ticketCode'] as String?) ?? '',
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      workerId: (json['workerId'] as num?)?.toInt(),
      wasteType: (json['wasteType'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      mediaData: json['mediaData'] as String?,
      locationAddress: (json['locationAddress'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'pending',
      priority: (json['priority'] as String?) ?? 'medium',
      createdAt: (json['createdAt'] as String?) ?? '',
      updatedAt: (json['updatedAt'] as String?) ?? '',
    );
  }
}

