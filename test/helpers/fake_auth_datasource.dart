import 'dart:async';

import 'package:vuangon_vuahoi/core/error/exceptions.dart';
import 'package:vuangon_vuahoi/features/auth/data/datasources/auth_remote_datasource.dart';

/// Stands in for Supabase Auth: [validCode] and [validPassword] sign in, anything
/// else fails with Supabase's error codes. Starts signed out unless [token] is set.
class FakeAuthDataSource implements AuthRemoteDataSource {
  static const validCode = '123456';
  static const validPassword = 'secret-pass';

  final _changes = StreamController<bool>.broadcast();
  String? token;
  String? codeSentTo;
  bool offline = false;

  @override
  String? get accessToken => token;

  @override
  Stream<bool> get changes async* {
    yield token != null;
    yield* _changes.stream;
  }

  void _online() {
    if (offline) throw const NetworkException('offline');
  }

  void _signIn(String email) {
    token = 'token-for-$email';
    _changes.add(true);
  }

  @override
  Future<void> sendCode(String email) async {
    _online();
    codeSentTo = email;
  }

  /// Where the last re-authentication code went (a signed-in user confirming a sensitive action).
  String? reauthCodeSentTo;
  var reauthCodesSent = 0;

  @override
  Future<void> sendReauthCode(String email) async {
    _online();
    reauthCodeSentTo = email;
    reauthCodesSent++;
  }

  @override
  Future<void> verifyCode(String email, String code) async {
    _online();
    if (code != validCode) throw const ServerException('Token has expired or is invalid', code: 'otp_expired', statusCode: 403);
    _signIn(email);
  }

  @override
  Future<void> signInWithPassword(String email, String password) async {
    _online();
    if (password != validPassword) {
      throw const ServerException('Invalid login credentials', code: 'invalid_credentials', statusCode: 400);
    }
    _signIn(email);
  }

  @override
  Future<void> signOut() async {
    token = null;
    _changes.add(false);
  }
}
