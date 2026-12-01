import 'package:flutter/foundation.dart';

import 'package:ournego/core/debugging/simulation/debug_simulation.dart';
import 'package:ournego/core/debugging/simulation/test_world/test_image_server.dart';

import 'package:ournego/features/business/domain/entities/app_schedule.dart';
import 'package:ournego/features/business/domain/entities/business_confirmation_answer.dart';
import 'package:ournego/features/business/domain/entities/business_report_reason.dart';
import 'package:ournego/features/business/domain/entities/business_review_status.dart';
import 'package:ournego/features/business/domain/entities/business_verification_progress.dart';
import 'package:ournego/features/business/domain/entities/owned_business_profile.dart';
import 'package:ournego/features/map/domain/entities/business.dart';
import 'package:ournego/features/map/domain/entities/business_hours.dart';
import 'package:ournego/features/map/domain/entities/business_type.dart';
import 'package:ournego/features/moderation/domain/entities/report_case.dart';
import 'package:ournego/features/moderation/domain/entities/review_decision.dart';
import 'package:ournego/features/moderation/domain/entities/review_listing.dart';
import 'package:ournego/features/moderation/domain/entities/review_log_entry.dart';

/// Ids of the simulated accounts. Never real user ids.
const testReviewerPrefix = 'debug-reviewer-';
const testNeighborPrefix = 'debug-neighbor-';

/// How many accounts of each simulated kind the panel offers.
const testNeighborCount = 5;
const testReviewerCount = 2;

/// Account id used when the real session reports or answers a test listing.
const testRealAccountId = 'debug-real-account';
const _testIdPrefix = 'debug-';

/// Abuse flag ids of the test world start here so they never collide with
/// real flags.
const firstFlagId = 1000000;

/// Whether [id] belongs to the in-memory test world.
bool isTestId(String? id) => id != null && id.startsWith(_testIdPrefix);

/// The user id of the simulated account in [simulation], or null when the real
/// session is used (or the owner account has no listing chosen).
String? testPersonaUserId(DebugSimulation simulation) =>
    switch (simulation.persona) {
      TestPersona.real => null,
      TestPersona.owner => testOwnerIdOf(
        simulation.ownerBusinessId ?? 'debug-biz-1',
      ),
      TestPersona.reviewer =>
        '$testReviewerPrefix${simulation.accountNumber(testReviewerCount)}',
      TestPersona.neighbor =>
        '$testNeighborPrefix${simulation.accountNumber(testNeighborCount)}',
    };

/// Display name of a test account.
String testProfileName(String id) {
  if (id.startsWith(testReviewerPrefix)) {
    return 'Administrador ${id.substring(testReviewerPrefix.length)}';
  }
  if (id.startsWith(testNeighborPrefix)) {
    return 'Vecino ${id.substring(testNeighborPrefix.length)}';
  }
  return 'Dueño de prueba';
}

String testOwnerIdOf(String businessId) => 'debug-owner-$businessId';

/// The trust rule values, the same as `private.trust_settings` in production.
class TestTrustRule {
  const TestTrustRule();

  /// Counted `yes` answers needed for the verification mark.
  final int confirmations = 5;

  /// Time since publication before the mark can be granted.
  final Duration window = const Duration(days: 7);

  /// `no_exists` share of yes + no_exists answers that blocks the mark.
  final double ratio = 0.2;

  /// Distinct `no_exists` / `inappropriate` reporters that hide a listing.
  final int hideThreshold = 3;
}

class TestReport {
  TestReport({
    required this.reporterId,
    required this.reason,
    this.note,
    this.status = 'open',
  });

  final String reporterId;
  final BusinessReportReason reason;
  final String? note;

  /// `open`, `dismissed` or `upheld`.
  String status;
}

/// One fake listing of the test world. Mutable: [TestWorld] is the only writer.
class TestBusiness {
  TestBusiness({
    required this.id,
    required this.name,
    required this.description,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.type,
    required this.scenario,
    required this.publishedAt,
    this.status = BusinessReviewStatus.approved,
    this.verifiedAt,
    this.paused = false,
    this.appealRequestedAt,
    this.rejectionReason,
    this.othersYes = 0,
    this.othersNoExists = 0,
    List<TestReport>? reports,
    List<ReviewLogEntry>? log,
    List<AbuseFlag>? flags,
  }) : reports = reports ?? [],
       log = log ?? [],
       flags = flags ?? [];

  final String id;
  String name;
  String description;
  String address;
  double latitude;
  double longitude;
  BusinessType type;
  String? phoneNumber;

  /// Weekly hours, 0 = Monday.
  List<BusinessHours> hours = [
    for (var day = 0; day < 6; day++)
      BusinessHours(dayOfWeek: day, openMinutes: 9 * 60, closeMinutes: 20 * 60),
  ];

  /// Ids of the photos, first is the main one. Resolved by [TestImageServer].
  final List<String> imageIds = [];

  /// What this listing is meant to exercise, shown in the debug panel.
  final String scenario;

  DateTime publishedAt;
  BusinessReviewStatus status;
  DateTime? verifiedAt;
  bool paused;
  DateTime? appealRequestedAt;
  String? rejectionReason;

  /// Answers from anonymous other neighbours.
  int othersYes;
  int othersNoExists;

  final List<TestReport> reports;
  final List<ReviewLogEntry> log;
  final List<AbuseFlag> flags;

  String get ownerId => testOwnerIdOf(id);
}

/// In-memory backend for the debug test accounts and fake businesses.
///
/// It applies the same trust rule as the database (confirmations, report
/// hiding, appeals, reviewer decisions) so the production screens can be tried
/// without touching real data. Resets when the app restarts.
class TestWorld extends ChangeNotifier {
  TestWorld({
    DateTime Function()? clock,
    TestTrustRule? rule,
    TestImageServer? imageServer,
  }) : _clock = clock ?? DateTime.now,
       rule = rule ?? const TestTrustRule(),
       images = imageServer ?? TestImageServer() {
    reset();
  }

  final DateTime Function() _clock;
  final TestTrustRule rule;
  final TestImageServer images;

  final List<TestBusiness> businesses = [];

  /// The neighbour account's own answers, by business id.
  /// Answers by account, then listing.
  final Map<String, Map<String, BusinessConfirmationAnswer>> _answers = {};
  final Set<String> _reported = {};

  /// Favourites by account.
  final Map<String, Set<String>> _favorites = {};
  int _logId = 0;
  int _flagId = firstFlagId;

  DateTime get now => _clock();

  /// Ids of the five fake listings, in display order.
  List<String> get businessIds => [for (final b in businesses) b.id];

  TestBusiness? byId(String? id) {
    for (final b in businesses) {
      if (b.id == id) return b;
    }
    return null;
  }

  /// Back to the initial five listings and no answers.
  void reset() {
    businesses.clear();
    _answers.clear();
    _reported.clear();
    _favorites.clear();
    _logId = 0;
    _flagId = firstFlagId;
    final t = now;
    TestBusiness make(
      String n,
      String name,
      String description,
      String scenario,
      BusinessType type,
      int ageDays,
      double dLat,
      double dLng,
    ) => TestBusiness(
      id: 'debug-biz-$n',
      name: name,
      description: description,
      address: 'Calle de prueba $n, Ciudad Guzmán',
      latitude: 19.7086 + dLat,
      longitude: -103.4641 + dLng,
      type: type,
      scenario: scenario,
      publishedAt: t.subtract(Duration(days: ageDays)),
    );

    businesses.addAll([
      make(
        '1',
        'Panadería La Nueva',
        'Negocio de prueba recién publicado.',
        'Nuevo: 1 día, 0 confirmaciones',
        BusinessType.drinkAndEat,
        1,
        0.0012,
        0.0008,
      ),
      make(
        '2',
        'Taquería El Cerro',
        'Negocio de prueba a una confirmación de verificarse.',
        'Casi verificado: 8 días, 4 de 5 confirmaciones',
        BusinessType.drinkAndEat,
        8,
        -0.0010,
        0.0014,
      )..othersYes = 4,
      make(
        '3',
        'Ferretería Don Beto',
        'Negocio de prueba ya verificado.',
        'Verificado: 10 días, 5 confirmaciones',
        BusinessType.constructionAndHome,
        10,
        0.0020,
        -0.0012,
      )..othersYes = 5,
      make(
        '4',
        'Papelería Aurora',
        'Negocio de prueba oculto por reportes.',
        'Oculto por reportes: 3 reportes, se puede apelar',
        BusinessType.shop,
        12,
        -0.0018,
        -0.0010,
      ),
      make(
        '5',
        'Cafetería Los Arcos',
        'Negocio de prueba con verificación pausada.',
        'Pausado por anillo de votos: 5 confirmaciones, sin marca',
        BusinessType.drinkAndEat,
        9,
        0.0003,
        -0.0024,
      )..othersYes = 5,
    ]);

    for (final b in businesses) {
      for (var i = 0; i < 3; i++) {
        b.imageIds.add('${b.id}-seed-$i');
      }
    }
    _hideWithReports(byId('debug-biz-4')!);
    final ring = byId('debug-biz-5')!
      ..paused = true
      ..flags.add(AbuseFlag(id: ++_flagId, signal: 'same_period'));
    _log(ring, ring.status, ring.status, 'system', 'verification_paused');
    for (final b in businesses) {
      _recompute(b);
    }
    notifyListeners();
  }

  void _hideWithReports(TestBusiness b) {
    for (var i = 1; i <= 3; i++) {
      b.reports.add(
        TestReport(
          reporterId: 'debug-other-$i',
          reason: BusinessReportReason.noExists,
        ),
      );
    }
    final from = b.status;
    b.status = BusinessReviewStatus.underReview;
    b.verifiedAt = null;
    _log(b, from, b.status, 'system', 'reports');
  }

  void _log(
    TestBusiness b,
    BusinessReviewStatus? from,
    BusinessReviewStatus to,
    String role,
    String? reason, {
    String? actorId,
  }) {
    b.log.insert(
      0,
      ReviewLogEntry(
        id: ++_logId,
        from: from,
        to: to,
        actorRole: ReviewActorRole.fromWire(role),
        actorId: actorId,
        reason: reason,
        createdAt: now,
      ),
    );
  }

  // --- Counts ------------------------------------------------------------

  Iterable<String> _accountsAnswering(
    TestBusiness b,
    BusinessConfirmationAnswer answer,
  ) => [
    for (final entry in _answers.entries)
      if (entry.value[b.id] == answer) entry.key,
  ];

  int yesCount(TestBusiness b) =>
      b.othersYes +
      _accountsAnswering(b, BusinessConfirmationAnswer.yes).length;

  int noCount(TestBusiness b) =>
      b.othersNoExists +
      _accountsAnswering(b, BusinessConfirmationAnswer.noExists).length;

  int openReports(TestBusiness b) =>
      b.reports.where((r) => r.status == 'open').length;

  // --- Trust rule --------------------------------------------------------

  /// Same rule as `private.recompute_business_trust`.
  void _recompute(TestBusiness b) {
    final yes = yesCount(b);
    final no = noCount(b);
    final eligible =
        b.status == BusinessReviewStatus.approved &&
        !b.paused &&
        !now.isBefore(b.publishedAt.add(rule.window)) &&
        yes >= rule.confirmations &&
        openReports(b) == 0 &&
        no / (yes + no == 0 ? 1 : yes + no) < rule.ratio;
    if (eligible && b.verifiedAt == null) {
      b.verifiedAt = now;
      _log(b, b.status, b.status, 'system', 'verified');
    } else if (!eligible && b.verifiedAt != null) {
      b.verifiedAt = null;
      _log(b, b.status, b.status, 'system', 'verification_revoked');
    }
  }

  /// Same rule as `private.evaluate_report_hiding`: enough distinct
  /// `no_exists` / `inappropriate` signals hide an approved listing.
  void _evaluateHiding(TestBusiness b) {
    if (b.status != BusinessReviewStatus.approved) return;
    for (final reason in [
      BusinessReportReason.noExists,
      BusinessReportReason.inappropriate,
    ]) {
      final reporters = <String>{
        for (final r in b.reports)
          if (r.status == 'open' && r.reason == reason) r.reporterId,
        if (reason == BusinessReportReason.noExists) ...[
          for (var i = 0; i < b.othersNoExists; i++) 'debug-no-$i',
          ..._accountsAnswering(b, BusinessConfirmationAnswer.noExists),
        ],
      };
      if (reporters.length >= rule.hideThreshold) {
        final from = b.status;
        b.status = BusinessReviewStatus.underReview;
        b.verifiedAt = null;
        _log(b, from, b.status, 'system', 'reports');
        return;
      }
    }
  }

  // --- Neighbour actions -------------------------------------------------

  BusinessConfirmationAnswer? myAnswer(String account, String businessId) =>
      _answers[account]?[businessId];

  /// The first answer wins, like the server.
  BusinessConfirmationAnswer submitAnswer(
    String account,
    String businessId,
    BusinessConfirmationAnswer answer,
  ) {
    final existing = myAnswer(account, businessId);
    if (existing != null) return existing;
    final b = byId(businessId);
    if (b == null) return answer;
    (_answers[account] ??= {})[businessId] = answer;
    _evaluateHiding(b);
    _recompute(b);
    notifyListeners();
    return answer;
  }

  /// One open report per account and listing; repeating is a no-op.
  void submitReport(
    String account,
    String businessId,
    BusinessReportReason reason,
    String? note,
  ) {
    final b = byId(businessId);
    if (b == null || !_reported.add('$account|$businessId')) return;
    b.reports.add(TestReport(reporterId: account, reason: reason, note: note));
    _evaluateHiding(b);
    _recompute(b);
    notifyListeners();
  }

  bool isFavorite(String account, String id) =>
      _favorites[account]?.contains(id) ?? false;

  /// Accounts that have the listing as favourite.
  int favoriteCount(String id) =>
      _favorites.values.where((ids) => ids.contains(id)).length;

  void setFavorite(String account, String id, bool value) {
    final ids = _favorites[account] ??= {};
    value ? ids.add(id) : ids.remove(id);
    notifyListeners();
  }

  // --- Owner -------------------------------------------------------------

  BusinessVerificationProgress progress(String businessId) {
    final b = byId(businessId)!;
    final remaining = b.publishedAt.add(rule.window).difference(now);
    return BusinessVerificationProgress(
      confirmations: yesCount(b),
      required: rule.confirmations,
      windowDays: rule.window.inDays,
      daysRemaining: remaining.isNegative
          ? 0
          : (remaining.inMinutes / Duration.minutesPerDay).ceil(),
      verified: b.verifiedAt != null,
    );
  }

  Map<BusinessReportReason, int> openReportSummary(String businessId) {
    final summary = <BusinessReportReason, int>{};
    for (final r in byId(businessId)!.reports) {
      if (r.status == 'open') {
        summary[r.reason] = (summary[r.reason] ?? 0) + 1;
      }
    }
    return summary;
  }

  /// While hidden or approved with open reports; repeating keeps the first.
  bool appeal(String businessId) {
    final b = byId(businessId);
    final hidden = b?.status == BusinessReviewStatus.underReview;
    final withReports =
        b?.status == BusinessReviewStatus.approved && openReports(b!) > 0;
    if (b == null || !(hidden || withReports)) return false;
    if (b.appealRequestedAt == null) {
      b.appealRequestedAt = now;
      _log(b, b.status, b.status, 'owner', 'appeal', actorId: b.ownerId);
    }
    notifyListeners();
    return true;
  }

  // --- Reviewer ----------------------------------------------------------

  List<ReportCase> reportCases() {
    final cases = <ReportCase>[];
    for (final b in businesses) {
      final open = b.reports.where((r) => r.status == 'open').toList();
      final flags = List<AbuseFlag>.of(b.flags);
      final hidden = b.status == BusinessReviewStatus.underReview;
      if (!hidden && open.isEmpty && flags.isEmpty) continue;
      final byReason = <BusinessReportReason, List<TestReport>>{};
      for (final r in open) {
        byReason.putIfAbsent(r.reason, () => []).add(r);
      }
      cases.add(
        ReportCase(
          businessId: b.id,
          name: b.name,
          address: b.address,
          status: b.status,
          appealRequestedAt: b.appealRequestedAt,
          isOwnBusiness: false,
          reporters: {for (final r in open) r.reporterId}.length,
          reasons: [
            for (final e in byReason.entries)
              ReportCaseReason(
                reason: e.key,
                count: e.value.length,
                notes: [
                  for (final r in e.value)
                    if (r.note != null && r.note!.isNotEmpty) r.note!,
                ],
              ),
          ],
          flags: flags,
        ),
      );
    }
    cases.sort((a, b) {
      if (a.isAppeal != b.isAppeal) return a.isAppeal ? -1 : 1;
      return a.name.compareTo(b.name);
    });
    return cases;
  }

  /// Dismiss restores a hidden listing; uphold withdraws it with [reason].
  void resolveReports(
    String actor,
    String businessId,
    ReportCaseDecision decision,
    String? reason,
  ) {
    final b = byId(businessId);
    if (b == null) return;
    final from = b.status;
    for (final r in b.reports.where((r) => r.status == 'open')) {
      r.status = decision == ReportCaseDecision.dismiss
          ? 'dismissed'
          : 'upheld';
    }
    if (decision == ReportCaseDecision.dismiss) {
      if (from == BusinessReviewStatus.underReview) {
        b.status = BusinessReviewStatus.approved;
        _log(b, from, b.status, 'reviewer', reason, actorId: actor);
      } else {
        _log(b, from, from, 'system', 'reports_dismissed');
      }
      b.appealRequestedAt = null;
    } else {
      b.status = BusinessReviewStatus.withdrawn;
      b.rejectionReason = reason;
      b.verifiedAt = null;
      b.appealRequestedAt = null;
      _log(b, from, b.status, 'reviewer', reason, actorId: actor);
    }
    _recompute(b);
    notifyListeners();
  }

  void resolveFlag(String actor, int flagId, {required bool release}) {
    for (final b in businesses) {
      final index = b.flags.indexWhere((f) => f.id == flagId);
      if (index < 0) continue;
      b.flags.removeAt(index);
      if (release && b.flags.isEmpty) b.paused = false;
      _log(
        b,
        b.status,
        b.status,
        'reviewer',
        release ? 'verification_released' : 'verification_kept_paused',
        actorId: actor,
      );
      _recompute(b);
      notifyListeners();
      return;
    }
  }

  /// Listings in [status] for the queue and the published tab.
  List<ReviewListing> listings(BusinessReviewStatus status) => [
    for (final b in businesses)
      if (b.status == status)
        ReviewListing(
          id: b.id,
          name: b.name,
          description: b.description,
          category: b.type.index,
          address: b.address,
          phoneNumber: b.phoneNumber,
          images: _urls(b),
          latitude: b.latitude,
          longitude: b.longitude,
          status: b.status,
          submittedAt: b.publishedAt,
          reason: b.rejectionReason,
        ),
  ];

  /// The owner asks for a new review of a rejected or withdrawn listing.
  bool submitForReview(String businessId) {
    final b = byId(businessId);
    if (b == null || !b.status.canRequestReview) return false;
    final from = b.status;
    b.status = BusinessReviewStatus.pending;
    b.rejectionReason = null;
    _log(b, from, b.status, 'owner', null, actorId: b.ownerId);
    notifyListeners();
    return true;
  }

  /// Applies a reviewer decision; returns false when stale.
  bool decide(
    String actor,
    String businessId,
    ReviewDecision decision,
    String? reason,
  ) {
    final b = byId(businessId);
    if (b == null || b.status != decision.requiredStatus) return false;
    final from = b.status;
    b.status = decision.resultingStatus;
    if (b.status == BusinessReviewStatus.withdrawn) {
      b.rejectionReason = reason;
      b.verifiedAt = null;
    }
    _log(b, from, b.status, 'reviewer', reason, actorId: actor);
    _recompute(b);
    notifyListeners();
    return true;
  }

  // --- Debug controls ----------------------------------------------------

  /// Adds one anonymous neighbour's `yes` or `no_exists` answer.
  void addOtherAnswer(String businessId, BusinessConfirmationAnswer answer) {
    final b = byId(businessId);
    if (b == null) return;
    if (answer == BusinessConfirmationAnswer.yes) b.othersYes++;
    if (answer == BusinessConfirmationAnswer.noExists) b.othersNoExists++;
    _evaluateHiding(b);
    _recompute(b);
    notifyListeners();
  }

  /// Adds one report from another neighbour, with a fresh reporter id.
  void addOtherReport(String businessId, BusinessReportReason reason) {
    final b = byId(businessId);
    if (b == null) return;
    b.reports.add(
      TestReport(
        reporterId: 'debug-other-${b.reports.length + 10}',
        reason: reason,
      ),
    );
    _evaluateHiding(b);
    _recompute(b);
    notifyListeners();
  }

  /// Raises a vote-ring flag: pauses verification until a reviewer decides.
  void raiseFlag(String businessId, {String signal = 'burst'}) {
    final b = byId(businessId);
    if (b == null) return;
    b.paused = true;
    b.flags.add(AbuseFlag(id: ++_flagId, signal: signal));
    _recompute(b);
    notifyListeners();
  }

  /// Moves every listing's publication back [days] days, like waiting.
  void advanceDays(int days) {
    for (final b in businesses) {
      b.publishedAt = b.publishedAt.subtract(Duration(days: days));
      _recompute(b);
    }
    notifyListeners();
  }

  // --- Projections -------------------------------------------------------

  /// The listings the public map shows: approved ones only.
  List<Business> publicBusinesses() => [
    for (final b in businesses)
      if (b.status == BusinessReviewStatus.approved) toBusiness(b),
  ];

  /// Changes whenever anything in the world changes; lets streams re-emit.
  int get revision => _revision;
  int _revision = 0;

  @override
  void notifyListeners() {
    _revision++;
    super.notifyListeners();
  }

  Business toBusiness(TestBusiness b) => Business(
    id: b.id,
    name: b.name,
    description: b.description,
    ownerId: b.ownerId,
    address: b.address,
    phoneNumber: b.phoneNumber,
    latitude: b.latitude,
    longitude: b.longitude,
    type: b.type,
    images: _urls(b),
    visitCount: 0,
    hours: List.of(b.hours),
    publishedAt: b.publishedAt,
    verifiedAt: b.verifiedAt,
  );

  OwnedBusinessProfile owned(String businessId) {
    final b = byId(businessId)!;
    return OwnedBusinessProfile(
      id: b.id,
      name: b.name,
      description: b.description,
      category: b.type.index,
      address: b.address,
      phoneNumber: b.phoneNumber,
      latitude: b.latitude,
      longitude: b.longitude,
      images: _urls(b),
      hours: [
        for (final h in b.hours)
          AppSchedule(
            dayOfWeek: h.dayOfWeek,
            openMinutes: h.openMinutes,
            closeMinutes: h.closeMinutes,
          ),
      ],
      reviewStatus: b.status,
      rejectionReason: b.rejectionReason,
      submittedAt: b.publishedAt,
      reviewedAt: b.publishedAt,
      publishedAt: b.publishedAt,
      verifiedAt: b.verifiedAt,
      appealRequestedAt: b.appealRequestedAt,
    );
  }

  List<String> _urls(TestBusiness b) => [
    for (final id in b.imageIds) images.urlFor(id),
  ];

  // --- Owner edits -------------------------------------------------------

  void _edit(String businessId, void Function(TestBusiness b) change) {
    final b = byId(businessId);
    if (b == null) return;
    change(b);
    notifyListeners();
  }

  void editName(String id, String value) => _edit(id, (b) => b.name = value);

  void editDescription(String id, String value) =>
      _edit(id, (b) => b.description = value);

  void editLocation(String id, String address, double lat, double lng) =>
      _edit(id, (b) {
        b.address = address;
        b.latitude = lat;
        b.longitude = lng;
      });

  void editCategory(String id, int category) => _edit(
    id,
    (b) => b.type = category >= 0 && category < BusinessType.values.length
        ? BusinessType.values[category]
        : BusinessType.unknown,
  );

  void editPhone(String id, String? value) =>
      _edit(id, (b) => b.phoneNumber = value);

  void editHours(String id, List<AppSchedule> value) => _edit(
    id,
    (b) => b.hours = [
      for (final h in value)
        BusinessHours(
          dayOfWeek: h.dayOfWeek,
          openMinutes: h.openMinutes,
          closeMinutes: h.closeMinutes,
        ),
    ],
  );

  int _uploads = 0;

  /// Stores an uploaded photo; it shows next to the generated ones.
  void addImage(String id, Uint8List bytes) => _edit(id, (b) {
    final imageId = '$id-upload-${++_uploads}';
    images.put(imageId, bytes);
    b.imageIds.add(imageId);
  });

  void deleteImage(String id, String url) => _edit(id, (b) {
    final imageId = images.idOf(url);
    if (imageId == null) return;
    b.imageIds.remove(imageId);
    images.remove(imageId);
  });

  /// Saves the photo order from a list of URLs; unknown URLs are ignored.
  void reorderImages(String id, List<String> urls) => _edit(id, (b) {
    final ordered = [
      for (final url in urls)
        if (images.idOf(url) case final imageId?
            when b.imageIds.contains(imageId))
          imageId,
    ];
    if (ordered.length != b.imageIds.length) return;
    b.imageIds
      ..clear()
      ..addAll(ordered);
  });
}
