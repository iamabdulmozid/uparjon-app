import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/error/failure.dart';
import '../../../core/services/snackbar_service.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/utils/validators.dart';
import '../data/auth_repository.dart';
import 'password_reset_controller.dart';
import 'phone_verification.dart';
import 'widgets/otp_input.dart';

/// What the code on this screen confirms.
enum OtpPurpose {
  /// `/auth/forgot-password` sent it; a correct one leads on to setting a
  /// new password.
  passwordReset,

  /// Sign-up sent it by SMS; a correct one verifies the phone, which earning
  /// and the sign-up bonus wait for (API changes 2026-11-30 §1–2).
  phoneVerification,
}

/// OTP verification (Figma: "OTP 1/2"), for a password reset or for the
/// phone number given at sign-up.
class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({
    super.key,
    required this.emailOrPhone,
    this.purpose = OtpPurpose.passwordReset,
    this.sendOnOpen = false,
  });

  /// Where the code went. For [OtpPurpose.phoneVerification] it may be
  /// empty: the signed-in user's phone is then read from their profile.
  final String emailOrPhone;
  final OtpPurpose purpose;

  /// Text a fresh code as the screen opens — the earlier one may have
  /// expired (codes live 10 minutes).
  final bool sendOnOpen;

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  static const int _codeLength = 6;
  static const int _resendSeconds = 60;

  String _code = '';
  int _secondsLeft = _resendSeconds;
  Timer? _timer;

  /// Where the code goes; null while the profile is being read.
  String? _contact;
  String? _contactError;

  bool get _verifyingPhone => widget.purpose == OtpPurpose.phoneVerification;

  @override
  void initState() {
    super.initState();
    if (widget.emailOrPhone.isNotEmpty) {
      _contact = widget.emailOrPhone;
      if (widget.sendOnOpen) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _send());
      } else {
        _startCountdown();
      }
    } else {
      unawaited(_loadPhone());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadPhone() async {
    try {
      final status = await ref.read(authRepositoryProvider).phoneStatus();
      if (!mounted) return;
      if (status.verified) {
        // Verified elsewhere since the refusal: nothing left to do here.
        _done();
        return;
      }
      if (status.phone == null) {
        setState(() => _contactError = 'We could not find your phone number.');
        return;
      }
      setState(() => _contact = status.phone);
      if (widget.sendOnOpen) {
        await _send();
      } else {
        _startCountdown();
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _contactError = Failure.from(error).message);
    }
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _secondsLeft = _resendSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  /// Sends a code; the countdown starts only once one is on its way.
  Future<bool> _send() async {
    final contact = _contact;
    if (contact == null) return false;
    final ok = _verifyingPhone
        ? await ref
              .read(phoneVerificationControllerProvider.notifier)
              .resend(contact)
        : await ref
              .read(passwordResetControllerProvider.notifier)
              .requestOtp(contact);
    if (!mounted) return false;
    if (ok) {
      _startCountdown();
    } else {
      // Over the code limit or offline: let the user ask again.
      setState(() => _secondsLeft = 0);
    }
    return ok;
  }

  Future<void> _resend() async {
    if (await _send()) SnackbarService.showSuccess('We sent you a new code.');
  }

  Future<void> _submit() async {
    final contact = _contact;
    if (contact == null) return;
    if (_code.length != _codeLength) {
      SnackbarService.showError('Enter the $_codeLength digit code.');
      return;
    }

    if (_verifyingPhone) {
      final ok = await ref
          .read(phoneVerificationControllerProvider.notifier)
          .verify(phone: contact, otp: _code);
      if (!mounted || !ok) return;
      SnackbarService.showSuccess('Your phone number is verified.');
      _done();
      return;
    }

    final ok = await ref
        .read(passwordResetControllerProvider.notifier)
        .verifyOtp(emailOrPhone: contact, otp: _code);
    if (!mounted || !ok) return;

    context.pushNamed(
      Routes.resetPassword,
      queryParameters: {'otp': _code, 'contact': contact},
    );
  }

  /// Phone verified (or found verified): back to where the refusal came
  /// from, or on into the app straight after sign-up.
  void _done() {
    if (context.canPop()) {
      context.pop(true);
    } else {
      context.goNamed(Routes.home);
    }
  }

  void _back() {
    if (context.canPop()) {
      context.pop(false);
    } else {
      // Straight after sign-up there is nothing behind this screen. The
      // account works without the code, short of earning, so let them in.
      context.goNamed(Routes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _verifyingPhone
        ? ref.watch(phoneVerificationControllerProvider).isLoading
        : ref.watch(passwordResetControllerProvider).isLoading;
    final contact = _contact;

    return Scaffold(
      backgroundColor: AppColors.creamLight,
      appBar: AppBar(
        backgroundColor: AppColors.creamLight,
        surfaceTintColor: Colors.transparent,
        title: Text(
          _verifyingPhone ? 'Verify Your Phone' : 'Verify Your Code',
          style: const TextStyle(fontSize: 18, color: AppColors.ink),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          color: AppColors.ink,
          onPressed: _back,
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(26, 8, 26, 32),
          child: Column(
            children: [
              Image.asset(AppAssets.otpIllustration, width: 200, height: 200),
              const SizedBox(height: 32),
              Text(
                contact == null
                    ? _contactError ?? 'Getting your phone number…'
                    : _verifyingPhone
                    ? "We've sent a $_codeLength digit code to your phone:\n"
                          '${Validators.maskContact(contact)}'
                    : "We've sent a $_codeLength digit OTP to:\n"
                          '${Validators.maskContact(contact)}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 40),
              const Text(
                'Enter your OTP',
                style: TextStyle(fontSize: 20, color: AppColors.hint),
              ),
              const SizedBox(height: 24),
              OtpInput(
                length: _codeLength,
                onChanged: (v) => setState(() => _code = v),
                onCompleted: (_) => _submit(),
              ),
              const SizedBox(height: 20),
              if (contact != null)
                _ResendRow(secondsLeft: _secondsLeft, onResend: _resend),
              const SizedBox(height: 48),
              AppButton(
                label: _verifyingPhone ? 'Verify' : 'Next',
                loading: busy,
                onPressed: contact == null ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResendRow extends StatelessWidget {
  const _ResendRow({required this.secondsLeft, required this.onResend});

  final int secondsLeft;
  final VoidCallback onResend;

  @override
  Widget build(BuildContext context) {
    if (secondsLeft == 0) {
      return GestureDetector(
        onTap: onResend,
        child: const Text(
          'Resend code',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.link,
          ),
        ),
      );
    }

    return Text.rich(
      TextSpan(
        text: 'Resend in ',
        style: const TextStyle(fontSize: 14, color: AppColors.slate),
        children: [
          TextSpan(
            text: '${secondsLeft}s',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.amberLight,
            ),
          ),
        ],
      ),
    );
  }
}
