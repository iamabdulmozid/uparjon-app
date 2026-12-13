import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../device/device_identity.dart';

/// Sends the install id as `X-Device-Id` on every call, as on sign-in. The
/// reward risk checks use it to spot accounts sharing a device: an
/// onboarding reward from a call without it cannot be checked (API changes
/// 2026-12-02 §2).
class DeviceInterceptor extends Interceptor {
  DeviceInterceptor(this._ref);

  final Ref _ref;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers['X-Device-Id'] = _ref.read(deviceIdentityProvider).id;
    handler.next(options);
  }
}
