import 'package:equatable/equatable.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/me.dart';

enum AuthSession { unknown, signedOut, signedIn }

class AuthState extends Equatable {
  const AuthState({this.session = AuthSession.unknown, this.status = Status.initial, this.me, this.failure});

  final AuthSession session;

  /// Loading `GET /me`, while signed in.
  final Status status;
  final Me? me;
  final Failure? failure;

  @override
  List<Object?> get props => [session, status, me, failure];

  // No email or phone in logs.
  @override
  String toString() =>
      '${session.name}(${status.name}${me == null ? '' : me!.profile == null ? ', no profile' : ', profile'}${failure == null ? '' : ', $failure'})';
}
