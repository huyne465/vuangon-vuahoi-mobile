import 'package:equatable/equatable.dart';

import '../../domain/entities/me.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

/// Starts following the Supabase session. Added once, when the app starts.
class AuthStarted extends AuthEvent {
  const AuthStarted();
}

/// Events that (re)load the account. One at a time, the newest wins: signing out
/// while `GET /me` is still loading must not bring the account back.
sealed class AuthSessionEvent extends AuthEvent {
  const AuthSessionEvent();
}

/// Supabase reports a sign-in or sign-out.
class AuthSessionChanged extends AuthSessionEvent {
  const AuthSessionChanged(this.signedIn);
  final bool signedIn;

  @override
  List<Object?> get props => [signedIn];
}

/// "Thử lại" after `GET /me` failed.
class AuthMeRequested extends AuthSessionEvent {
  const AuthMeRequested();
}

/// The profile form saved; no need to reload the whole account.
class AuthProfileChanged extends AuthEvent {
  const AuthProfileChanged(this.profile);
  final Profile profile;

  @override
  List<Object?> get props => [profile];
}

class AuthSignOutRequested extends AuthEvent {
  const AuthSignOutRequested();
}
