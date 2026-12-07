import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../domain/usecases/auth_usecases.dart';
import 'sign_in_event.dart';
import 'sign_in_state.dart';

/// The sign-in form. On success Supabase reports the session and [AuthBloc] takes over.
class SignInBloc extends Bloc<SignInEvent, SignInState> {
  SignInBloc({required this.sendCode, required this.verifyCode, required this.signInWithPassword})
      : super(const SignInState()) {
    on<SignInEvent>(_onEvent, transformer: droppable()); // one request at a time; extra taps are ignored
  }

  final SendCodeUsecase sendCode;
  final VerifyCodeUsecase verifyCode;
  final SignInWithPasswordUsecase signInWithPassword;

  Future<void> _onEvent(SignInEvent event, Emitter<SignInState> emit) async {
    if (event is SignInReset) return emit(const SignInState());

    final sentTo = state.codeSentTo;
    emit(SignInState(status: Status.loading, codeSentTo: sentTo));
    final result = await switch (event) {
      SignInCodeRequested(:final email) => sendCode(email),
      SignInCodeSubmitted(:final code) => verifyCode((email: sentTo!, code: code)),
      SignInPasswordSubmitted(:final email, :final password) =>
        signInWithPassword((email: email, password: password)),
      SignInReset() => throw StateError('handled above'),
    };
    emit(result.fold(
      (failure) => SignInState(status: Status.failure, codeSentTo: sentTo, failure: failure),
      (_) => SignInState(
        status: Status.success,
        codeSentTo: event is SignInCodeRequested ? event.email.trim() : sentTo,
      ),
    ));
  }
}
