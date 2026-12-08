import 'ticket.dart';

/// Real-time worker tracking snapshot returned by `GET /api/tickets/:id/worker-location`.
class TicketTrackingSnapshot {
  const TicketTrackingSnapshot({
    required this.available,
    this.reason,
    this.latitude,
    this.longitude,
    this.accuracy,
    this.heading,
    this.speed,
    this.updatedAt,
    this.distanceMeters,
    this.bearingDegrees,
    this.etaMinutes,
    this.durationSeconds,
    this.nearby = false,
    this.ticket,
    this.polyline = const [],
  });

  final bool available;
  final String? reason;
  final double? latitude;
  final double? longitude;
  final double? accuracy;
  final double? heading;
  final double? speed;
  final String? updatedAt;
  final int? distanceMeters;
  final int? bearingDegrees;
  final int? etaMinutes;
  final int? durationSeconds;
  final bool nearby;
  final Ticket? ticket;
  final List<List<double>> polyline;

  bool get hasCoordinates => latitude != null && longitude != null;

  int get estimatedEtaMinutes {
    if (etaMinutes != null && etaMinutes! > 0) return etaMinutes!;
    final meters = distanceMeters;
    if (meters == null || meters <= 0) return 1;
    // Assume ~22 km/h (~366 m/min) urban collection speed when backend omits ETA.
    return (meters / 366).ceil().clamp(1, 90);
  }

  factory TicketTrackingSnapshot.fromJson(Map<String, dynamic> json) {
    final nestedLocation =
        json['location'] is Map ? (json['location'] as Map).cast<String, dynamic>() : null;
    final rawPolyline = json['polyline'];
    final parsedPolyline = <List<double>>[];
    if (rawPolyline is List) {
      for (final point in rawPolyline) {
        if (point is List && point.length >= 2 && point[0] is num && point[1] is num) {
          parsedPolyline.add([(point[0] as num).toDouble(), (point[1] as num).toDouble()]);
        }
      }
    }

    return TicketTrackingSnapshot(
      available: (json['available'] as bool?) ?? false,
      reason: json['reason'] as String?,
      latitude: (json['latitude'] as num? ?? nestedLocation?['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num? ?? nestedLocation?['longitude'] as num?)?.toDouble(),
      accuracy: (json['accuracy'] as num? ?? nestedLocation?['accuracy'] as num?)?.toDouble(),
      heading: (json['heading'] as num? ?? nestedLocation?['heading'] as num?)?.toDouble(),
      speed: (json['speed'] as num? ?? nestedLocation?['speed'] as num?)?.toDouble(),
      updatedAt: (json['updatedAt'] as String?) ?? (nestedLocation?['updatedAt'] as String?),
      distanceMeters: (json['distanceMeters'] as num?)?.round(),
      bearingDegrees: (json['bearingDegrees'] as num?)?.round(),
      etaMinutes: (json['etaMinutes'] as num?)?.round(),
      durationSeconds: (json['durationSeconds'] as num?)?.round(),
      nearby: (json['nearby'] as bool?) ?? false,
      ticket: json['ticket'] is Map
          ? Ticket.fromJson((json['ticket'] as Map).cast<String, dynamic>())
          : null,
      polyline: parsedPolyline,
    );
  }
}
