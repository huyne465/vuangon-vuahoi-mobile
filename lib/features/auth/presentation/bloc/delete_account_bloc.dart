import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/abstracts/base_usecase.dart';
import '../../../../core/error/failures.dart';
import '../../domain/usecases/auth_usecases.dart';

sealed class DeleteAccountEvent extends Equatable {
  const DeleteAccountEvent();

  @override
  List<Object?> get props => [];
}

/// "Gửi mã xác nhận" (also "Gửi lại mã").
class DeleteCodeRequested extends DeleteAccountEvent {
  const DeleteCodeRequested(this.email);
  final String email;

  @override
  List<Object?> get props => [email];
}

/// The code was typed: verify it, then delete. After a failed delete, again retries only the delete.
class DeleteCodeSubmitted extends DeleteAccountEvent {
  const DeleteCodeSubmitted(this.email, this.code);
  final String email;
  final String code;

  @override
  List<Object?> get props => [email, code];
}

class DeleteAccountState extends Equatable {
  const DeleteAccountState({
    this.status = Status.initial,
    this.failure,
    this.codeSentTo,
    this.verified = false,
  });
  final Status status;
  final Failure? failure;

  /// Set once the code email is on its way: the screen asks for the code.
  final String? codeSentTo;

  /// The code was accepted, so the session is fresh enough for `DELETE /me`.
  final bool verified;

  @override
  List<Object?> get props => [status, failure, codeSentTo, verified];

  @override
  String toString() => '${status.name}(${codeSentTo == null ? 'no code' : 'code sent'}${verified ? ', verified' : ''}${failure == null ? '' : ', $failure'})';
}

/// Email code first (Supabase re-authentication), then `DELETE /me`. On success the session is already gone.
class DeleteAccountBloc extends Bloc<DeleteAccountEvent, DeleteAccountState> {
  DeleteAccountBloc({required this.sendCode, required this.verifyCode, required this.deleteAccount})
      : super(const DeleteAccountState()) {
    on<DeleteCodeRequested>(_onRequested, transformer: droppable());
    on<DeleteCodeSubmitted>(_onSubmitted, transformer: droppable());
  }

  final SendReauthCodeUsecase sendCode;
  final VerifyCodeUsecase verifyCode;
  final DeleteAccountUsecase deleteAccount;

  Future<void> _onRequested(DeleteCodeRequested event, Emitter<DeleteAccountState> emit) async {
    emit(DeleteAccountState(status: Status.loading, codeSentTo: state.codeSentTo));
    final result = await sendCode(event.email);
    emit(result.fold(
      (failure) => DeleteAccountState(status: Status.failure, failure: failure, codeSentTo: state.codeSentTo),
      (_) => DeleteAccountState(status: Status.initial, codeSentTo: event.email),
    ));
  }

  Future<void> _onSubmitted(DeleteCodeSubmitted event, Emitter<DeleteAccountState> emit) async {
    final sentTo = state.codeSentTo;
    emit(DeleteAccountState(status: Status.loading, codeSentTo: sentTo, verified: state.verified));
    if (!state.verified) {
      final verify = await verifyCode((email: event.email, code: event.code));
      if (verify.isLeft()) {
        emit(DeleteAccountState(
          status: Status.failure,
          failure: verify.fold((f) => f, (_) => null),
          codeSentTo: sentTo,
        ));
        return;
      }
    }
    final result = await deleteAccount(const NoParams());
    emit(result.fold(
      // The server wants a newer code (REAUTH_REQUIRED): back to the first step.
      (failure) => failure is ServerFailure && failure.code == 'REAUTH_REQUIRED'
          ? DeleteAccountState(status: Status.failure, failure: failure)
          : DeleteAccountState(status: Status.failure, failure: failure, codeSentTo: sentTo, verified: true),
      (_) => const DeleteAccountState(status: Status.success),
    ));
  }
}
