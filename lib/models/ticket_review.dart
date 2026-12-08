/// Review submitted by a citizen after a completed ticket, plus aggregate rating summary.
class TicketReview {
  const TicketReview({
    required this.id,
    required this.ticketId,
    required this.workerId,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  final int id;
  final int ticketId;
  final int workerId;
  final int rating;
  final String comment;
  final String createdAt;

  factory TicketReview.fromJson(Map<String, dynamic> json) {
    return TicketReview(
      id: (json['id'] as num?)?.toInt() ?? 0,
      ticketId: (json['ticketId'] as num?)?.toInt() ?? 0,
      workerId: (json['workerId'] as num?)?.toInt() ?? 0,
      rating: (json['rating'] as num?)?.toInt() ?? 0,
      comment: (json['comment'] as String?) ?? '',
      createdAt: (json['createdAt'] as String?) ?? '',
    );
  }
}

class WorkerReviewsSummary {
  const WorkerReviewsSummary({
    required this.ratingAverage,
    required this.ratingCount,
    required this.reviews,
  });

  final double ratingAverage;
  final int ratingCount;
  final List<TicketReview> reviews;

  factory WorkerReviewsSummary.fromJson(Map<String, dynamic> json) {
    final rawReviews = json['reviews'];
    return WorkerReviewsSummary(
      ratingAverage: (json['ratingAverage'] as num?)?.toDouble() ?? 0,
      ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
      reviews: rawReviews is List
          ? rawReviews
              .whereType<Map>()
              .map((item) => TicketReview.fromJson(item.cast<String, dynamic>()))
              .toList()
          : const [],
    );
  }
}
