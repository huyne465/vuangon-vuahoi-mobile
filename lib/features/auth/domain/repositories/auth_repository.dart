import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/me.dart';

abstract class AuthRepository {
  /// Whether someone is signed in: the current answer first, then every change.
  Stream<bool> get signedInChanges;

  /// Emails a sign-in code; the account is created on first sign-in.
  Future<Either<Failure, Unit>> sendCode(String email);
  /// Emails a code to the signed-in user's own account, to confirm a sensitive action.
  Future<Either<Failure, Unit>> sendReauthCode(String email);
  Future<Either<Failure, Unit>> verifyCode(String email, String code);

  /// For store staff and the App Store reviewer, who cannot receive codes.
  Future<Either<Failure, Unit>> signInWithPassword(String email, String password);
  Future<Either<Failure, Unit>> signOut();

  /// `DELETE /me`: cancels open tickets and erases the personal data. Does not sign out.
  Future<Either<Failure, Unit>> deleteAccount();

  Future<Either<Failure, Me>> getMe();
  Future<Either<Failure, Profile>> saveProfile(Profile profile);
}
