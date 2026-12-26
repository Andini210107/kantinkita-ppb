class CashTransaction {
  final String id;
  final String title;
  final String subtitle;
  final int amount;
  final bool isIncome;
  final String status;
  final String method;

  const CashTransaction({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.isIncome,
    required this.status,
    required this.method,
  });
}

class StallReview {
  final String id;
  final String reviewerName;
  final String initials;
  final String timeLabel;
  final String menuSummary;
  final double rating;
  final String comment;
  String reply;

  StallReview({
    required this.id,
    required this.reviewerName,
    required this.initials,
    required this.timeLabel,
    required this.menuSummary,
    required this.rating,
    required this.comment,
    this.reply = '',
  });
}
