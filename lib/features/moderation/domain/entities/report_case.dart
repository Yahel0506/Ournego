import 'package:ournego/features/business/domain/entities/business_report_reason.dart';
import 'package:ournego/features/business/domain/entities/business_review_status.dart';

/// One reported reason of a [ReportCase] with how many open reports carry it.
class ReportCaseReason {
  final BusinessReportReason? reason;
  final int count;
  final List<String> notes;

  const ReportCaseReason({
    required this.reason,
    required this.count,
    required this.notes,
  });
}

/// A possible vote ring found by the server: verification is paused until
/// moderation releases or keeps the pause.
class AbuseFlag {
  final int id;
  final String signal;

  const AbuseFlag({required this.id, required this.signal});
}

/// A listing that moderation has to resolve because of reports: hidden by the
/// automatic rule (`underReview`) or approved with open reports that do not
/// hide. Reporter identities are never part of it, only their number.
class ReportCase {
  final String businessId;
  final String name;
  final String address;
  final BusinessReviewStatus status;
  final DateTime? appealRequestedAt;
  final bool isOwnBusiness;
  final int reporters;
  final List<ReportCaseReason> reasons;
  final List<AbuseFlag> flags;

  const ReportCase({
    required this.businessId,
    required this.name,
    required this.address,
    required this.status,
    required this.appealRequestedAt,
    required this.isOwnBusiness,
    required this.reporters,
    required this.reasons,
    this.flags = const [],
  });

  bool get isHidden => status == BusinessReviewStatus.underReview;
  bool get isAppeal => appealRequestedAt != null;
  bool get hasOpenReports => reasons.isNotEmpty;
}

/// What moderation decides about a [ReportCase].
enum ReportCaseDecision {
  /// Reports are dismissed; a hidden listing is published again.
  dismiss('dismiss'),

  /// Reports are upheld; the listing is withdrawn with a reason.
  uphold('uphold');

  const ReportCaseDecision(this.wire);

  final String wire;
}
