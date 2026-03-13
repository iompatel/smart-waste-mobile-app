class DashboardSummary {
  const DashboardSummary({
    required this.totalUsers,
    required this.totalWorkers,
    required this.totalTickets,
    required this.pendingTickets,
  });

  final int totalUsers;
  final int totalWorkers;
  final int totalTickets;
  final int pendingTickets;

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    return DashboardSummary(
      totalUsers: (json['totalUsers'] as num?)?.toInt() ?? 0,
      totalWorkers: (json['totalWorkers'] as num?)?.toInt() ?? 0,
      totalTickets: (json['totalTickets'] as num?)?.toInt() ?? 0,
      pendingTickets: (json['pendingTickets'] as num?)?.toInt() ?? 0,
    );
  }
}

