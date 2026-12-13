/// Central route table. Navigate by name: `context.goNamed(Routes.login)`.
abstract final class Routes {
  static const String splash = 'splash';
  static const String splashPath = '/';

  static const String welcome = 'welcome';
  static const String welcomePath = '/welcome';

  static const String onboarding = 'onboarding';
  static const String onboardingPath = '/onboarding';

  static const String login = 'login';
  static const String loginPath = '/login';

  static const String signup = 'signup';
  static const String signupPath = '/signup';

  static const String forgotPassword = 'forgot-password';
  static const String forgotPasswordPath = '/forgot-password';

  /// Takes a `contact` query parameter (phone or email).
  static const String otp = 'otp';
  static const String otpPath = '/otp';

  /// Confirms the phone with the sign-up code. Takes an optional `contact`
  /// (the phone; read from the profile when missing) and `send=1` to text a
  /// fresh code on opening. Pops `true` once verified; opened with nothing
  /// to pop back to, it goes home instead.
  static const String verifyPhone = 'verify-phone';
  static const String verifyPhonePath = '/verify-phone';

  /// Takes `otp` and `contact` query parameters.
  static const String resetPassword = 'reset-password';
  static const String resetPasswordPath = '/reset-password';

  static const String home = 'home';
  static const String homePath = '/home';

  /// One earning category (`ads`, `surveys`, `quizzes`, `campaigns`) — the
  /// `kind` path parameter is an `EarnTaskKind.slug`.
  static const String earnList = 'earn-list';
  static const String earnListPath = '/earn/:kind';

  /// Earning content. Each takes an `id` path parameter.
  ///
  /// A campaign item — ad, quiz or survey — by its item id.
  static const String contentItem = 'content-item';
  static const String contentItemPath = '/earn/items/:id';

  /// A standalone survey (`source: STANDALONE`).
  static const String survey = 'survey';
  static const String surveyPath = '/earn/surveys/:id';

  /// A standalone quiz (`source: STANDALONE`).
  static const String quiz = 'quiz';
  static const String quizPath = '/earn/quizzes/:id';

  /// A campaign's items.
  static const String campaign = 'campaign';
  static const String campaignPath = '/earn/campaigns/:id';

  // Registered as features land: wallet, profile, menu...
}
