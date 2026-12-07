import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/abstracts/base_usecase.dart';
import '../../../../core/error/failures.dart';
import '../../domain/usecases/auth_usecases.dart';

class DeleteAccountConfirmed extends Equatable {
  const DeleteAccountConfirmed();

  @override
  List<Object?> get props => [];
}

class DeleteAccountState extends Equatable {
  const DeleteAccountState({this.status = Status.initial, this.failure});
  final Status status;
  final Failure? failure;

  @override
  List<Object?> get props => [status, failure];

  @override
  String toString() => '${status.name}(${failure ?? ''})';
}

/// "Xóa vĩnh viễn". On success the session is already gone and the app shows the signed-out tab.
class DeleteAccountBloc extends Bloc<DeleteAccountConfirmed, DeleteAccountState> {
  DeleteAccountBloc({required this.deleteAccount}) : super(const DeleteAccountState()) {
    on<DeleteAccountConfirmed>(_onConfirmed, transformer: droppable());
  }

  final DeleteAccountUsecase deleteAccount;

  Future<void> _onConfirmed(DeleteAccountConfirmed event, Emitter<DeleteAccountState> emit) async {
    emit(const DeleteAccountState(status: Status.loading));
    final result = await deleteAccount(const NoParams());
    emit(result.fold(
      (failure) => DeleteAccountState(status: Status.failure, failure: failure),
      (_) => const DeleteAccountState(status: Status.success),
    ));
  }
}
