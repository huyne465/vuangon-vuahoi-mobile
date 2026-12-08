import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_repository.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/me.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';
import '../datasources/me_remote_datasource.dart';

class AuthRepositoryImpl with BaseRepository implements AuthRepository {
  AuthRepositoryImpl({required this.auth, required this.me});
  final AuthRemoteDataSource auth;
  final MeRemoteDataSource me;

  @override
  Stream<bool> get signedInChanges => auth.changes.distinct();

  @override
  Future<Either<Failure, Unit>> sendCode(String email) => guard(() async {
        await auth.sendCode(email);
        return unit;
      });

  @override
  Future<Either<Failure, Unit>> sendReauthCode(String email) => guard(() async {
        await auth.sendReauthCode(email);
        return unit;
      });

  @override
  Future<Either<Failure, Unit>> verifyCode(String email, String code) => guard(() async {
        await auth.verifyCode(email, code);
        return unit;
      });

  @override
  Future<Either<Failure, Unit>> signInWithPassword(String email, String password) => guard(() async {
        await auth.signInWithPassword(email, password);
        return unit;
      });

  @override
  Future<Either<Failure, Unit>> signOut() => guard(() async {
        await auth.signOut();
        return unit;
      });

  @override
  Future<Either<Failure, Unit>> deleteAccount() => guard(() async {
        await me.deleteAccount();
        return unit;
      });

  @override
  Future<Either<Failure, Me>> getMe() => guard(me.getMe);

  @override
  Future<Either<Failure, Profile>> saveProfile(Profile profile) => guard(() => me.saveProfile(profile));
}
