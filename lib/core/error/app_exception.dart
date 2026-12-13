/// Typed exception thrown by the data layer (network/storage).
///
/// Data sources throw [AppException]; repositories/controllers convert it to
/// a [Failure] (see `failure.dart`) before it reaches the UI.
class AppException implements Exception {
  const AppException(
    this.kind, {
    this.message,
    this.statusCode,
    this.errorCode,
    this.fieldErrors = const {},
  });

  final AppExceptionKind kind;

  /// Server-provided or diagnostic message (not necessarily user-facing).
  final String? message;
  final int? statusCode;

  /// Stable machine-readable code from the API envelope, e.g.
  /// `BAD_CREDENTIALS`. Branch on this, never on [message] — the backend
  /// treats the human text as changeable.
  final String? errorCode;

  /// Field-level validation errors, keyed by form field name.
  final Map<String, String> fieldErrors;

  @override
  String toString() =>
      'AppException($kind, code: $errorCode, status: $statusCode, $message)';
}

enum AppExceptionKind {
  /// No connectivity / DNS / socket-level problems.
  network,

  /// Request or response timed out.
  timeout,

  /// 401/403 — invalid or expired session.
  unauthorized,

  /// 4xx — the request was understood but rejected (validation etc.).
  badRequest,

  /// 5xx — server-side error.
  server,

  /// Response could not be parsed into the expected model.
  parsing,

  /// Anything else.
  unknown,
}

/// Error codes the app branches on. See `API_Collection/docs/error-codes.md`.
abstract final class ApiErrorCodes {
  static const String badCredentials = 'BAD_CREDENTIALS';
  static const String invalidCredentials = 'INVALID_CREDENTIALS';
  static const String invalidToken = 'INVALID_TOKEN';

  /// What the live API actually returns for an expired/garbage bearer token
  /// (the handover docs say `INVALID_TOKEN`; staging says this).
  static const String unauthorized = 'UNAUTHORIZED';
  static const String accessDenied = 'ACCESS_DENIED';
  static const String accountLocked = 'ACCOUNT_LOCKED';
  static const String accountDisabled = 'ACCOUNT_DISABLED';
  static const String accountSuspended = 'ACCOUNT_SUSPENDED';
  static const String validationError = 'VALIDATION_ERROR';
  static const String businessError = 'BUSINESS_ERROR';
  static const String duplicateRequest = 'DUPLICATE_REQUEST';
  static const String kycRequired = 'KYC_REQUIRED';

  /// The server's catch-all for "this cannot happen twice". It arrives as a
  /// **500**, but it is a domain rule, not an outage: replaying a
  /// reward-producing submit answers
  /// `Duplicate transaction: … has already been processed`.
  static const String illegalState = 'ILLEGAL_STATE';

  /// `409`: the reward for this ad was already claimed — from a second view
  /// or a repeated answer submission (media quiz guide v2).
  static const String alreadyClaimed = 'ALREADY_CLAIMED';
  static const String campaignNotEligible = 'CAMPAIGN_NOT_ELIGIBLE';
  static const String insufficientBalance = 'INSUFFICIENT_BALANCE';
  static const String notFound = 'NOT_FOUND';

  // Campaign participation rules (API changes 2026-10-11 §4 and 2026-11-11
  // §1). Each is also what `/campaigns/{id}/availability` returns as `code`
  // and a content item as `unavailableCode`; the server's message is safe to
  // show.

  /// `409`: scheduled, the start time has not come yet.
  static const String campaignNotStarted = 'CAMPAIGN_NOT_STARTED';
  static const String campaignEnded = 'CAMPAIGN_ENDED';

  /// `409`: paused, cancelled or otherwise not live.
  static const String campaignInactive = 'CAMPAIGN_INACTIVE';
  static const String campaignBudgetExhausted = 'CAMPAIGN_BUDGET_EXHAUSTED';

  /// `409`: live, but outside the hours it is shown in.
  static const String outsideDeliverySchedule = 'OUTSIDE_DELIVERY_SCHEDULE';

  /// `409`: the campaign has shown all the views it may today.
  static const String dailyViewCapReached = 'DAILY_VIEW_CAP_REACHED';
  static const String participantTargetReached = 'PARTICIPANT_TARGET_REACHED';

  /// `409`: the cashback product is no longer sold.
  static const String productIneligible = 'PRODUCT_INELIGIBLE';

  /// `403` — a rule about the user's profile, not their session.
  static const String notInTargetAudience = 'NOT_IN_TARGET_AUDIENCE';

  /// `409`: the user already completed this campaign item.
  static const String duplicateParticipation = 'DUPLICATE_PARTICIPATION';

  /// `400`: a question was missed, answered twice, or answered in the wrong
  /// format.
  static const String invalidAnswer = 'INVALID_ANSWER';

  /// Only ever an item's `unavailableCode`: a standalone survey has no free
  /// slot right now.
  static const String surveyFull = 'SURVEY_FULL';

  /// `403`: a new user must finish the onboarding surveys and quiz before
  /// any other survey, quiz, ad or campaign opens (V4 hand-off). A rule
  /// about the account's progress, not its session.
  static const String onboardingRequired = 'ONBOARDING_REQUIRED';

  /// `403`: the phone was never confirmed with the sign-up code, so nothing
  /// that earns or moves money may run (API changes 2026-11-30 §1). Reading
  /// still works.
  static const String phoneNotVerified = 'PHONE_NOT_VERIFIED';

  /// `403`: a high fraud-risk account (2026-11-27 §3–4).
  static const String accountUnderReview = 'ACCOUNT_UNDER_REVIEW';

  /// `403`: the user is the campaign's advertiser or in its company
  /// (2026-11-28 §6).
  static const String ownCampaign = 'OWN_CAMPAIGN';

  /// `409`: the item belongs to the other arm of an A/B experiment.
  static const String experimentOtherVariant = 'EXPERIMENT_OTHER_VARIANT';

  // The ad-view flow's refusals (2026-11-29 §3). They used to arrive as
  // `500 ILLEGAL_STATE`; that is still matched for older servers.

  /// `409`: the view was completed already, or ended (FAILED) — a new view
  /// must be started to watch the ad again.
  static const String adViewEnded = 'AD_VIEW_ENDED';

  /// `422`: completed before the server's `requiredSeconds` had passed. The
  /// view stays open, so completing it again later succeeds.
  static const String watchTimeTooShort = 'WATCH_TIME_TOO_SHORT';

  /// `429`: 100 completed views today (Bangladesh day).
  static const String dailyLimitReached = 'DAILY_LIMIT_REACHED';

  /// `409`: the ad was paused, rejected or sent back to review — also after
  /// the view started (2026-12-04-e §2).
  static const String adNotActive = 'AD_NOT_ACTIVE';
  static const String campaignNotActive = 'CAMPAIGN_NOT_ACTIVE';
  static const String campaignNotRunning = 'CAMPAIGN_NOT_RUNNING';
  static const String adViewLimitReached = 'AD_VIEW_LIMIT_REACHED';

  /// `409`, on `/ad-views/{id}/answers`.
  static const String adNotViewed = 'AD_NOT_VIEWED';
  static const String adViewNotCompleted = 'AD_VIEW_NOT_COMPLETED';
  static const String quizAttemptsExhausted = 'QUIZ_ATTEMPTS_EXHAUSTED';
  static const String answersAlreadySubmitted = 'ANSWERS_ALREADY_SUBMITTED';
  static const String adHasNoQuestions = 'AD_HAS_NO_QUESTIONS';

  // Standalone quizzes and surveys (2026-11-29 §18, §22; 2026-12-04-c §1).

  static const String quizNotActive = 'QUIZ_NOT_ACTIVE';
  static const String quizAlreadyCompleted = 'QUIZ_ALREADY_COMPLETED';
  static const String quizNotStarted = 'QUIZ_NOT_STARTED';
  static const String quizClosed = 'QUIZ_CLOSED';
  static const String surveyNotStarted = 'SURVEY_NOT_STARTED';
  static const String surveyClosed = 'SURVEY_CLOSED';

  // Idempotency-Key misuse (2026-11-27 §6).

  /// `409`: the first request with this key is still running.
  static const String idempotencyInProgress = 'IDEMPOTENCY_IN_PROGRESS';

  /// `422`: the key was used before with a different body.
  static const String idempotencyKeyReused = 'IDEMPOTENCY_KEY_REUSED';

  /// The refusals after which the item is gone for this user, so its card
  /// should leave the lists.
  static const Set<String> itemGone = {
    adNotActive,
    campaignNotActive,
    campaignNotRunning,
    campaignBudgetExhausted,
    adViewLimitReached,
    quizNotActive,
    quizNotStarted,
    quizClosed,
    surveyNotStarted,
    surveyClosed,
    surveyFull,
    notFound,
  };
}
