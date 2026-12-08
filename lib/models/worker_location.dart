/// Active ticket attached to a live worker entry from `/api/admin/worker-locations`.
class WorkerActiveTicket {
  const WorkerActiveTicket({
    required this.id,
    required this.ticketCode,
    required this.status,
    required this.locationAddress,
    this.locationLatitude,
    this.locationLongitude,
  });

  final int id;
  final String ticketCode;
  final String status;
  final String locationAddress;
  final double? locationLatitude;
  final double? locationLongitude;

  factory WorkerActiveTicket.fromJson(Map<String, dynamic> json) {
    return WorkerActiveTicket(
      id: (json['id'] as num?)?.toInt() ?? 0,
      ticketCode: (json['ticketCode'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'assigned',
      locationAddress: (json['locationAddress'] as String?) ?? '',
      locationLatitude: (json['locationLatitude'] as num?)?.toDouble(),
      locationLongitude: (json['locationLongitude'] as num?)?.toDouble(),
    );
  }
}

class WorkerGpsPoint {
  const WorkerGpsPoint({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    this.heading,
    this.speed,
    this.updatedAt,
  });

  final double latitude;
  final double longitude;
  final double accuracy;
  final double? heading;
  final double? speed;
  final String? updatedAt;

  factory WorkerGpsPoint.fromJson(Map<String, dynamic> json) {
    return WorkerGpsPoint(
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
      accuracy: (json['accuracy'] as num?)?.toDouble() ?? 0,
      heading: (json['heading'] as num?)?.toDouble(),
      speed: (json['speed'] as num?)?.toDouble(),
      updatedAt: json['updatedAt'] as String?,
    );
  }
}

class WorkerLiveLocation {
  const WorkerLiveLocation({
    required this.workerId,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.workerOnline,
    this.lastSeenAt,
    this.location,
    this.activeTickets = const [],
  });

  final int workerId;
  final String firstName;
  final String lastName;
  final String email;
  final bool workerOnline;
  final String? lastSeenAt;
  final WorkerGpsPoint? location;
  final List<WorkerActiveTicket> activeTickets;

  String get fullName => '$firstName $lastName'.trim();

  factory WorkerLiveLocation.fromJson(Map<String, dynamic> json) {
    final activeRaw = json['activeTickets'];
    return WorkerLiveLocation(
      workerId: (json['workerId'] as num?)?.toInt() ?? 0,
      firstName: (json['firstName'] as String?) ?? '',
      lastName: (json['lastName'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      workerOnline: (json['workerOnline'] as bool?) ?? false,
      lastSeenAt: json['lastSeenAt'] as String?,
      location: json['location'] is Map
          ? WorkerGpsPoint.fromJson((json['location'] as Map).cast<String, dynamic>())
          : null,
      activeTickets: activeRaw is List
          ? activeRaw
              .whereType<Map>()
              .map((item) => WorkerActiveTicket.fromJson(item.cast<String, dynamic>()))
              .toList()
          : const [],
    );
  }
}

class WorkerLocationSnapshot {
  const WorkerLocationSnapshot({
    required this.workers,
    required this.updatedAt,
  });

  final List<WorkerLiveLocation> workers;
  final String updatedAt;

  factory WorkerLocationSnapshot.fromJson(Map<String, dynamic> json) {
    final workersRaw = json['workers'];
    return WorkerLocationSnapshot(
      workers: workersRaw is List
          ? workersRaw
              .whereType<Map>()
              .map((item) => WorkerLiveLocation.fromJson(item.cast<String, dynamic>()))
              .toList()
          : const [],
      updatedAt: (json['updatedAt'] as String?) ?? '',
    );
  }
}
