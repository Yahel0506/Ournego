/// Aggregate progress of the community verification of an owned listing.
///
/// Comes from `get_business_verification_progress`; it never carries who
/// confirmed.
class BusinessVerificationProgress {
  final int confirmations;
  final int required;
  final int daysRemaining;
  final bool verified;

  const BusinessVerificationProgress({
    required this.confirmations,
    required this.required,
    required this.daysRemaining,
    required this.verified,
  });

  factory BusinessVerificationProgress.fromJson(Map<String, dynamic> json) {
    return BusinessVerificationProgress(
      confirmations: (json['confirmations'] as num?)?.toInt() ?? 0,
      required: (json['required'] as num?)?.toInt() ?? 0,
      daysRemaining: (json['days_remaining'] as num?)?.toInt() ?? 0,
      verified: json['verified'] as bool? ?? false,
    );
  }
}
