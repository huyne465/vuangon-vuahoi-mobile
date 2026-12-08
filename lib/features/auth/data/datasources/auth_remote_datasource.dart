import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/logging/app_logger.dart';

/// Sign-in through Supabase Auth. Methods throw [ServerException] (with Supabase's
/// error code, e.g. `otp_expired`) or [NetworkException]. Tests swap in a fake.
abstract class AuthRemoteDataSource {
  /// The current access token, read by AuthInterceptor on every API request.
  String? get accessToken;

  /// True while signed in: the current state first, then every change.
  Stream<bool> get changes;

  Future<void> sendCode(String email);
  /// Emails a code to an existing account (never creates one): re-authentication for sensitive actions.
  Future<void> sendReauthCode(String email);
  Future<void> verifyCode(String email, String code);
  Future<void> signInWithPassword(String email, String password);
  Future<void> signOut();
}

class SupabaseAuthDataSource implements AuthRemoteDataSource {
  SupabaseAuthDataSource(this.auth);
  final GoTrueClient auth;

  @override
  String? get accessToken => auth.currentSession?.accessToken;

  @override
  Stream<bool> get changes async* {
    yield auth.currentSession != null;
    yield* auth.onAuthStateChange.map((state) => state.session != null);
  }

  @override
  Future<void> sendCode(String email) => _call(() => auth.signInWithOtp(email: email, shouldCreateUser: true));

  @override
  Future<void> sendReauthCode(String email) => _call(() => auth.signInWithOtp(email: email, shouldCreateUser: false));

  @override
  Future<void> verifyCode(String email, String code) =>
      _call(() => auth.verifyOTP(email: email, token: code, type: OtpType.email));

  @override
  Future<void> signInWithPassword(String email, String password) =>
      _call(() => auth.signInWithPassword(email: email, password: password));

  /// Supabase drops the session on the phone before telling the server,
  /// so a failed request still signs the user out here.
  @override
  Future<void> signOut() async {
    try {
      await auth.signOut();
    } on AuthException catch (e) {
      AppLogger.w('Auth', 'sign-out not sent to Supabase: ${e.message}');
    }
  }

  Future<void> _call(Future<Object?> Function() request) async {
    try {
      await request();
    } on AuthRetryableFetchException catch (e) {
      final status = e.statusCode;
      if (status == null) throw NetworkException(e.message); // no answer at all
      throw ServerException(e.message, code: 'HTTP_$status', statusCode: int.tryParse(status));
    } on AuthException catch (e) {
      throw ServerException(e.message, code: e.code ?? 'HTTP_${e.statusCode}', statusCode: int.tryParse(e.statusCode ?? ''));
    }
  }
}
