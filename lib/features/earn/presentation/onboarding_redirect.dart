import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../app/shell/shell_tab.dart';
import '../../../core/error/app_exception.dart';
import '../../../core/error/failure.dart';
import '../../../core/services/snackbar_service.dart';
import 'earn_providers.dart';

/// `403 ONBOARDING_REQUIRED`: a new user opened something other than the
/// onboarding surveys and quiz, through a deep link or a list that went
/// stale (V4 hand-off).
bool isOnboardingRequired(Object? error) =>
    error != null &&
    Failure.from(error).code == ApiErrorCodes.onboardingRequired;

/// Takes the user back to the Uparjon tab with fresh lists, where only the
/// onboarding cards are offered, instead of showing the refusal as an error.
void returnToEarnTab(BuildContext context, WidgetRef ref) {
  invalidateEarnFeeds(ref);
  ref.read(shellTabProvider.notifier).select(ShellTab.earn);
  SnackbarService.showInfo(
    'Finish your welcome surveys first to unlock more tasks.',
  );
  context.go(Routes.homePath);
}
