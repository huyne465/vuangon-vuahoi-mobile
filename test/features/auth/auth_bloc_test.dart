import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/core/abstracts/base_state.dart';
import 'package:vuangon_vuahoi/core/error/failures.dart';
import 'package:vuangon_vuahoi/features/auth/domain/entities/me.dart';
import 'package:vuangon_vuahoi/features/auth/domain/repositories/auth_repository.dart';
import 'package:vuangon_vuahoi/features/auth/domain/usecases/auth_usecases.dart';
import 'package:vuangon_vuahoi/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vuangon_vuahoi/features/auth/presentation/bloc/auth_event.dart';
import 'package:vuangon_vuahoi/features/auth/presentation/bloc/auth_state.dart';

const _an = Me(id: 'user-1', email: 'an@example.com', isAdmin: false, profile: null);

/// Supabase's session as a stream the test drives; [me] answers `GET /me`.
class _FakeAuth extends Fake implements AuthRepository {
  final session = StreamController<bool>();
  Future<Either<Failure, Me>> Function() me = () async => const Right(_an);
  var signedOut = false;

  @override
  Stream<bool> get signedInChanges => session.stream;

  @override
  Future<Either<Failure, Me>> getMe() => me();

  @override
  Future<Either<Failure, Unit>> signOut() async {
    signedOut = true;
    return const Right(unit);
  }
}

void main() {
  late _FakeAuth auth;
  late AuthBloc bloc;

  setUp(() {
    auth = _FakeAuth();
    bloc = AuthBloc(watchSignedIn: WatchSignedInUsecase(auth), getMe: GetMeUsecase(auth), signOut: SignOutUsecase(auth))
      ..add(const AuthStarted());
  });
  tearDown(() => bloc.close());

  test('no saved session: signed out', () async {
    auth.session.add(false);

    expect((await bloc.stream.first).session, AuthSession.signedOut);
  });

  test('signing in loads the account', () async {
    auth.session.add(true);

    await expectLater(
      bloc.stream.map((s) => (s.session, s.status, s.me)),
      emitsInOrder([(AuthSession.signedIn, Status.loading, null), (AuthSession.signedIn, Status.success, _an)]),
    );
  });

  test('signing out while the account is still loading keeps the user signed out', () async {
    final slow = Completer<Either<Failure, Me>>();
    auth.me = () => slow.future;
    auth.session.add(true);
    await bloc.stream.firstWhere((s) => s.status == Status.loading);

    auth.session.add(false);
    await bloc.stream.firstWhere((s) => s.session == AuthSession.signedOut);
    slow.complete(const Right(_an)); // the old answer arrives late
    await Future<void>.delayed(Duration.zero);

    expect(bloc.state.session, AuthSession.signedOut);
    expect(bloc.state.me, isNull);
  });

  test('a failed account load stays signed in and can be retried', () async {
    auth.me = () async => const Left(NetworkFailure('offline'));
    auth.session.add(true);
    final failed = await bloc.stream.firstWhere((s) => s.status == Status.failure);
    expect(failed.session, AuthSession.signedIn);
    expect(failed.failure, isA<NetworkFailure>());

    auth.me = () async => const Right(_an);
    bloc.add(const AuthMeRequested());

    expect((await bloc.stream.firstWhere((s) => s.status == Status.success)).me, _an);
  });

  test('a saved profile updates the account without reloading it', () async {
    auth.session.add(true);
    await bloc.stream.firstWhere((s) => s.status == Status.success);
    auth.me = () => throw StateError('should not reload');

    bloc.add(const AuthProfileChanged(Profile(fullName: 'An', phone: '+84912345678')));

    expect((await bloc.stream.first).me?.profile?.fullName, 'An');
  });

  test('signing out asks Supabase; the session stream then reports it', () async {
    auth.session.add(true);
    await bloc.stream.firstWhere((s) => s.status == Status.success);

    bloc.add(const AuthSignOutRequested());
    await Future<void>.delayed(Duration.zero);
    expect(auth.signedOut, isTrue);

    auth.session.add(false);
    expect((await bloc.stream.first).session, AuthSession.signedOut);
  });
}
