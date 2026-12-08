/// Chat message attached to a waste collection ticket.
class TicketMessage {
  const TicketMessage({
    required this.id,
    required this.ticketId,
    required this.senderId,
    required this.senderRole,
    required this.message,
    required this.readBy,
    required this.createdAt,
  });

  final int id;
  final int ticketId;
  final int senderId;
  final String senderRole;
  final String message;
  final List<int> readBy;
  final String createdAt;

  factory TicketMessage.fromJson(Map<String, dynamic> json) {
    final rawReadBy = json['readBy'];
    return TicketMessage(
      id: (json['id'] as num?)?.toInt() ?? 0,
      ticketId: (json['ticketId'] as num?)?.toInt() ?? 0,
      senderId: (json['senderId'] as num?)?.toInt() ?? 0,
      senderRole: (json['senderRole'] as String?) ?? 'user',
      message: (json['message'] as String?) ?? '',
      readBy: rawReadBy is List ? rawReadBy.whereType<num>().map((e) => e.toInt()).toList() : const [],
      createdAt: (json['createdAt'] as String?) ?? '',
    );
  }
}
