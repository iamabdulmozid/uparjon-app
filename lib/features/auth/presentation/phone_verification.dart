import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/error/app_exception.dart';
import '../../../core/error/failure.dart';
import '../data/auth_repository.dart';

/// Confirms the phone with the code sent at sign-up: `POST /auth/verify-otp`,
/// and `POST /auth/resend-otp` for a new one (API changes 2026-11-29 §11).
class PhoneVerificationController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  Future<bool> verify({required String phone, required String otp}) =>
      _run(() => _repo.verifyOtp(emailOrPhone: phone, otp: otp));

  Future<bool> resend(String phone) =>
      _run(() => _repo.resendSignupCode(phone));

  Future<bool> _run(Future<void> Function() action) async {
    state = const AsyncValue.loading();
    try {
      await action();
      state = const AsyncValue.data(null);
      return true;
    } catch (error, stackTrace) {
      state = AsyncValue.error(Failure.from(error), stackTrace);
      return false;
    }
  }
}

final phoneVerificationControllerProvider =
    AsyncNotifierProvider<PhoneVerificationController, void>(
      PhoneVerificationController.new,
    );

/// `403 PHONE_NOT_VERIFIED`: the account never entered its sign-up code, so
/// every earning or money call is refused (API changes 2026-11-30 §1).
bool isPhoneNotVerified(Object? error) =>
    error != null && Failure.from(error).code == ApiErrorCodes.phoneNotVerified;

/// Opens the code screen for the signed-in user's phone, sending a fresh
/// code: the one from sign-up may have expired. Completes with true once the
/// phone is verified.
Future<bool> openPhoneVerification(BuildContext context) async {
  final verified = await context.pushNamed<bool>(
    Routes.verifyPhone,
    queryParameters: {'send': '1'},
  );
  return verified ?? false;
}
