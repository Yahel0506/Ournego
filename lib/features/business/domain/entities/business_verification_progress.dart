/// Aggregate progress of the community verification of an owned listing.
///
/// Comes from `get_business_verification_progress`; it never carries who
/// confirmed.
class BusinessVerificationProgress {
  final int confirmations;
  final int required;
  final int daysRemaining;

  /// Length of the time criterion; 0 when there is none.
  final int windowDays;
  final bool verified;

  const BusinessVerificationProgress({
    required this.confirmations,
    required this.required,
    required this.daysRemaining,
    this.windowDays = 7,
    required this.verified,
  });

  factory BusinessVerificationProgress.fromJson(Map<String, dynamic> json) {
    return BusinessVerificationProgress(
      confirmations: (json['confirmations'] as num?)?.toInt() ?? 0,
      required: (json['required'] as num?)?.toInt() ?? 0,
      daysRemaining: (json['days_remaining'] as num?)?.toInt() ?? 0,
      windowDays: (json['window_days'] as num?)?.toInt() ?? 7,
      verified: json['verified'] as bool? ?? false,
    );
  }
}
