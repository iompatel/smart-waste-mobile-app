import 'ticket_review.dart';
import 'user.dart';

/// Single timeline entry recorded in `Ticket.statusHistory`.
class TicketStatusEvent {
  const TicketStatusEvent({
    required this.status,
    required this.actorId,
    required this.actorRole,
    required this.note,
    required this.createdAt,
  });

  final String status;
  final int? actorId;
  final String? actorRole;
  final String? note;
  final String createdAt;

  factory TicketStatusEvent.fromJson(Map<String, dynamic> json) {
    return TicketStatusEvent(
      status: (json['status'] as String?) ?? 'pending',
      actorId: (json['actorId'] as num?)?.toInt(),
      actorRole: json['actorRole'] as String?,
      note: json['note'] as String?,
      createdAt: (json['createdAt'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'status': status,
        'actorId': actorId,
        'actorRole': actorRole,
        'note': note,
        'createdAt': createdAt,
      };
}

/// Collection ticket model synchronized with SmartWasteWebPortal's `buildTicketRecords`.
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
    this.locationLatitude,
    this.locationLongitude,
    this.statusHistory = const [],
    this.acceptedAt,
    this.startedAt,
    this.completedAt,
    this.cancelledAt,
    this.cancelledBy,
    this.cancellationReason,
    this.scheduledFor,
    this.scheduledSlot,
    this.completionCode,
    this.completionMediaData,
    this.slaDueAt,
    this.slaOverdue = false,
    this.requester,
    this.assignedWorker,
    this.review,
  });

  final int id;
  final String ticketCode;
  final int userId;
  final int? workerId;
  final String wasteType;
  final String description;
  final String? mediaData;
  final String locationAddress;
  final double? locationLatitude;
  final double? locationLongitude;
  final String status;
  final String priority;
  final List<TicketStatusEvent> statusHistory;
  final String? acceptedAt;
  final String? startedAt;
  final String? completedAt;
  final String? cancelledAt;
  final int? cancelledBy;
  final String? cancellationReason;
  final String? scheduledFor;
  final String? scheduledSlot;
  final String? completionCode;
  final String? completionMediaData;
  final String? slaDueAt;
  final bool slaOverdue;
  final User? requester;
  final User? assignedWorker;
  final TicketReview? review;
  final String createdAt;
  final String updatedAt;

  bool get isClosed => status == 'completed' || status == 'cancelled';
  bool get hasCoordinates => locationLatitude != null && locationLongitude != null;

  factory Ticket.fromJson(Map<String, dynamic> json) {
    final historyRaw = json['statusHistory'];
    return Ticket(
      id: (json['id'] as num?)?.toInt() ?? 0,
      ticketCode: (json['ticketCode'] as String?) ?? '',
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      workerId: (json['workerId'] as num?)?.toInt(),
      wasteType: (json['wasteType'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      mediaData: json['mediaData'] as String?,
      locationAddress: (json['locationAddress'] as String?) ?? '',
      locationLatitude: (json['locationLatitude'] as num?)?.toDouble(),
      locationLongitude: (json['locationLongitude'] as num?)?.toDouble(),
      status: (json['status'] as String?) ?? 'pending',
      priority: (json['priority'] as String?) ?? 'medium',
      statusHistory: historyRaw is List
          ? historyRaw
              .whereType<Map>()
              .map((item) => TicketStatusEvent.fromJson(item.cast<String, dynamic>()))
              .toList()
          : const [],
      acceptedAt: json['acceptedAt'] as String?,
      startedAt: json['startedAt'] as String?,
      completedAt: json['completedAt'] as String?,
      cancelledAt: json['cancelledAt'] as String?,
      cancelledBy: (json['cancelledBy'] as num?)?.toInt(),
      cancellationReason: json['cancellationReason'] as String?,
      scheduledFor: json['scheduledFor'] as String?,
      scheduledSlot: json['scheduledSlot'] as String?,
      completionCode: json['completionCode'] as String?,
      completionMediaData: json['completionMediaData'] as String?,
      slaDueAt: json['slaDueAt'] as String?,
      slaOverdue: (json['slaOverdue'] as bool?) ?? false,
      requester: json['requester'] is Map
          ? User.fromJson((json['requester'] as Map).cast<String, dynamic>())
          : null,
      assignedWorker: json['assignedWorker'] is Map
          ? User.fromJson((json['assignedWorker'] as Map).cast<String, dynamic>())
          : null,
      review: json['review'] is Map
          ? TicketReview.fromJson((json['review'] as Map).cast<String, dynamic>())
          : null,
      createdAt: (json['createdAt'] as String?) ?? '',
      updatedAt: (json['updatedAt'] as String?) ?? '',
    );
  }
}
