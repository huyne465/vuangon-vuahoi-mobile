import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/abstracts/base_usecase.dart';
import '../../domain/usecases/auth_usecases.dart';
import 'auth_event.dart';
import 'auth_state.dart';

/// Who is signed in, for the whole app. Provided above the router (app.dart).
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required this.watchSignedIn, required this.getMe, required this.signOut}) : super(const AuthState()) {
    on<AuthStarted>(
      (event, emit) => emit.onEach<bool>(watchSignedIn(), onData: (signedIn) => add(AuthSessionChanged(signedIn))),
    );
    on<AuthSessionEvent>(_onSession, transformer: restartable());
    on<AuthProfileChanged>((event, emit) => emit(AuthState(
          session: state.session,
          status: state.status,
          me: state.me?.withProfile(event.profile),
        )));
    // The session stream reports the sign-out; nothing to emit here.
    on<AuthSignOutRequested>((event, emit) => signOut(const NoParams()), transformer: droppable());
  }

  final WatchSignedInUsecase watchSignedIn;
  final GetMeUsecase getMe;
  final SignOutUsecase signOut;

  Future<void> _onSession(AuthSessionEvent event, Emitter<AuthState> emit) async {
    final signedIn = switch (event) {
      AuthSessionChanged(:final signedIn) => signedIn,
      AuthMeRequested() => state.session == AuthSession.signedIn,
    };
    if (!signedIn) return emit(const AuthState(session: AuthSession.signedOut));

    emit(AuthState(session: AuthSession.signedIn, status: Status.loading, me: state.me));
    final result = await getMe(const NoParams());
    emit(result.fold(
      (failure) => AuthState(session: AuthSession.signedIn, status: Status.failure, me: state.me, failure: failure),
      (me) => AuthState(session: AuthSession.signedIn, status: Status.success, me: me),
    ));
  }
}
