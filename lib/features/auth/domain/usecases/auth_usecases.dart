import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_usecase.dart';
import '../../../../core/error/failures.dart';
import '../entities/me.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../reservations/domain/pickup_reminders.dart';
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

class SendReauthCodeUsecase extends UseCase<Unit, String> {
  SendReauthCodeUsecase(this.repository);
  final AuthRepository repository;

  @override
  Future<Either<Failure, Unit>> call(String email) => repository.sendReauthCode(_normalizeEmail(email));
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

/// Deletes the account on the server, then leaves nothing of it on the phone: reminders
/// are cancelled and the session ends. Once the server said yes, a local clean-up
/// problem must not turn the result into a failure.
class DeleteAccountUsecase extends UseCase<Unit, NoParams> {
  DeleteAccountUsecase({required this.repository, required this.reminders});
  final AuthRepository repository;
  final PickupReminders reminders;

  @override
  Future<Either<Failure, Unit>> call(NoParams params) async {
    final result = await repository.deleteAccount();
    if (result.isLeft()) return result;
    try {
      await reminders.cancelAll();
    } catch (e, st) {
      AppLogger.w('Account', 'reminders not cleared', error: e, stack: st);
    }
    await repository.signOut(); // the server session is gone already; the phone drops it either way
    return result;
  }
}
