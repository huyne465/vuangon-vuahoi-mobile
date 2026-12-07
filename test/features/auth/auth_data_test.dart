import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/core/abstracts/base_usecase.dart';
import 'package:vuangon_vuahoi/core/di/injection.dart';
import 'package:vuangon_vuahoi/core/error/failures.dart';
import 'package:vuangon_vuahoi/features/auth/domain/entities/me.dart';
import 'package:vuangon_vuahoi/features/auth/domain/usecases/auth_usecases.dart';

import '../../helpers/auth_fixtures.dart';
import '../../helpers/test_di.dart';

void main() {
  test('GET /me carries the session token and reads who is signed in', () async {
    final api = await useFakeApi(fakeMeApi(profile: {'fullName': 'Nguyễn Văn An', 'phone': '+84912345678'}));
    fakeAuth.token = 'session-token';

    final me = (await sl<GetMeUsecase>()(const NoParams())).getOrElse(() => throw 'failed');

    expect(api.last.headers['Authorization'], 'Bearer session-token');
    expect((me.id, me.email, me.isAdmin), ('user-1', 'an@example.com', false));
    expect((me.profile?.fullName, me.profile?.phone), ('Nguyễn Văn An', '+84912345678'));
  });

  test('a new account has no profile yet', () async {
    await useFakeApi(fakeMeApi());
    fakeAuth.token = 'session-token';

    final me = await sl<GetMeUsecase>()(const NoParams());

    expect(me.fold((_) => 'failed', (me) => me.profile), isNull);
  });

  test('saves the profile and keeps what the API stored', () async {
    final api = await useFakeApi(fakeMeApi());
    fakeAuth.token = 'session-token';

    final saved = (await sl<SaveProfileUsecase>()(const Profile(fullName: ' An ', phone: '0912 345 678')))
        .getOrElse(() => throw 'failed');

    expect(api.last.method, 'PUT');
    expect(api.last.data, {'fullName': ' An ', 'phone': '0912 345 678'});
    expect((saved.fullName, saved.phone), ('An', '+84912345678'));
  });

  test('emails are trimmed and lower-cased before they reach Supabase', () async {
    await useFakeApi();

    await sl<SendCodeUsecase>()('  An@Example.com ');

    expect(fakeAuth.codeSentTo, 'an@example.com');
  });

  test('a wrong code is a ServerFailure with the Supabase code', () async {
    await useFakeApi();

    final result = await sl<VerifyCodeUsecase>()((email: 'an@example.com', code: '000000'));

    expect(result.fold((f) => f, (_) => null), isA<ServerFailure>().having((f) => f.code, 'code', 'otp_expired'));
  });
}
