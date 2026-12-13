import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../storage/local_store.dart';

/// Tells the API which language to answer in: `bn` when the app is in
/// Bangla, `en` otherwise. Content the server translates — the onboarding
/// surveys and quiz today — comes back in that language.
///
/// Read per request, so a language change applies to the next call.
class LanguageInterceptor extends Interceptor {
  LanguageInterceptor(this._ref);

  final Ref _ref;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final locale = _ref.read(localStoreProvider).locale;
    options.headers['Accept-Language'] = locale == 'bn' ? 'bn' : 'en';
    handler.next(options);
  }
}
