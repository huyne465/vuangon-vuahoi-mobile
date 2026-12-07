import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vuangon_vuahoi/core/error/exceptions.dart';
import 'package:vuangon_vuahoi/features/auth/data/datasources/auth_remote_datasource.dart';

/// What Supabase Auth returns after a correct code: a session for [email].
Map<String, Object?> sessionJson(String email) {
  String part(Object json) => base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  final exp = DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/ 1000;
  return {
    'access_token': '${part({'alg': 'ES256'})}.${part({'sub': 'user-1', 'email': email, 'exp': exp})}.sig',
    'token_type': 'bearer',
    'expires_in': 3600,
    'expires_at': exp,
    'refresh_token': 'refresh',
    'user': {'id': 'user-1', 'aud': 'authenticated', 'email': email, 'app_metadata': {}, 'user_metadata': {}},
  };
}

void main() {
  late List<http.Request> requests;
  late http.Response Function(http.Request request) respond;

  // The real GoTrue client, with Supabase Auth replaced by [respond].
  SupabaseAuthDataSource build() => SupabaseAuthDataSource(GoTrueClient(
        url: 'https://auth.test/auth/v1',
        httpClient: MockClient((request) async {
          requests.add(request);
          return respond(request);
        }),
        autoRefreshToken: false,
        flowType: AuthFlowType.implicit, // PKCE needs storage for its verifier; typed codes do not use it
      ));

  http.Response error(int status, String code) =>
      http.Response(jsonEncode({'error_code': code, 'msg': 'from Supabase'}), status);

  setUp(() {
    requests = [];
    respond = (_) => http.Response('{}', 200);
  });

  test('asks Supabase to email a code, creating the account on first sign-in', () async {
    await build().sendCode('an@example.com');

    expect(requests.single.url.path, '/auth/v1/otp');
    expect(jsonDecode(requests.single.body), allOf(containsPair('email', 'an@example.com'), containsPair('create_user', true)));
  });

  test('a correct code signs in and provides the access token', () async {
    respond = (_) => http.Response(jsonEncode(sessionJson('an@example.com')), 200);
    final auth = build();
    expect(await auth.changes.first, isFalse);

    await auth.verifyCode('an@example.com', '123456');

    expect(requests.single.url.path, '/auth/v1/verify');
    expect(jsonDecode(requests.single.body), allOf(containsPair('token', '123456'), containsPair('type', 'email')));
    expect(auth.accessToken, isNotNull);
    expect(await auth.changes.first, isTrue);
  });

  test("a wrong or expired code keeps Supabase's error code", () async {
    respond = (_) => error(403, 'otp_expired');

    await expectLater(
      build().verifyCode('an@example.com', '000000'),
      throwsA(isA<ServerException>().having((e) => e.code, 'code', 'otp_expired').having((e) => e.statusCode, 'status', 403)),
    );
  });

  test('asking for a new code too soon is a rate-limit error', () async {
    respond = (_) => error(429, 'over_email_send_rate_limit');

    await expectLater(
      build().sendCode('an@example.com'),
      throwsA(isA<ServerException>().having((e) => e.code, 'code', 'over_email_send_rate_limit')),
    );
  });

  test('an outage at Supabase is a server error, not a lost connection', () async {
    respond = (_) => http.Response('upstream down', 503);

    await expectLater(
      build().sendCode('an@example.com'),
      throwsA(isA<ServerException>().having((e) => e.code, 'code', 'HTTP_503')),
    );
  });

  test('no connection is a network error', () async {
    respond = (_) => throw http.ClientException('offline');

    await expectLater(build().sendCode('an@example.com'), throwsA(isA<NetworkException>()));
  });

  test('signing out works offline: the session is dropped on the phone first', () async {
    respond = (_) => http.Response(jsonEncode(sessionJson('an@example.com')), 200);
    final auth = build();
    await auth.verifyCode('an@example.com', '123456');

    respond = (_) => throw http.ClientException('offline');
    await auth.signOut();

    expect(auth.accessToken, isNull);
    expect(await auth.changes.first, isFalse);
  });
}
