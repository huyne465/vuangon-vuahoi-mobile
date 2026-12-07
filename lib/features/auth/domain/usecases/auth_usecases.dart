import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_usecase.dart';
import '../../../../core/error/failures.dart';
import '../entities/me.dart';
import '../repositories/auth_repository.dart';

String _normalizeEmail(String email) => email.trim().toLowerCase();

class WatchSignedInUsecase {
  WatchSignedInUsecase(this.repository);
  final AuthRepository repository;

  Stream<bool> call() => repository.signedInChanges;
}

class SendCodeUsecase extends UseCase<Unit, String> {
  SendCodeUsecase(this.repository);
  final AuthRepository repository;

  @override
  Future<Either<Failure, Unit>> call(String email) => repository.sendCode(_normalizeEmail(email));
}

class VerifyCodeUsecase extends UseCase<Unit, ({String email, String code})> {
  VerifyCodeUsecase(this.repository);
  final AuthRepository repository;

  @override
  Future<Either<Failure, Unit>> call(({String email, String code}) params) =>
      repository.verifyCode(_normalizeEmail(params.email), params.code.trim());
}

class SignInWithPasswordUsecase extends UseCase<Unit, ({String email, String password})> {
  SignInWithPasswordUsecase(this.repository);
  final AuthRepository repository;

  @override
  Future<Either<Failure, Unit>> call(({String email, String password}) params) =>
      repository.signInWithPassword(_normalizeEmail(params.email), params.password);
}

class SignOutUsecase extends UseCase<Unit, NoParams> {
  SignOutUsecase(this.repository);
  final AuthRepository repository;

  @override
  Future<Either<Failure, Unit>> call(NoParams params) => repository.signOut();
}

class GetMeUsecase extends UseCase<Me, NoParams> {
  GetMeUsecase(this.repository);
  final AuthRepository repository;

  @override
  Future<Either<Failure, Me>> call(NoParams params) => repository.getMe();
}

class SaveProfileUsecase extends UseCase<Profile, Profile> {
  SaveProfileUsecase(this.repository);
  final AuthRepository repository;

  @override
  Future<Either<Failure, Profile>> call(Profile profile) => repository.saveProfile(profile);
}
