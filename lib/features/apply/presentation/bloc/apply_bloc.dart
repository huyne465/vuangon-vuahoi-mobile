import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/store_application.dart';
import '../../domain/usecases/application_usecases.dart';

class ApplySubmitted {
  const ApplySubmitted(this.form);
  final ApplicationForm form;
}

class ApplyState extends Equatable {
  const ApplyState({this.status = Status.initial, this.failure});

  /// loading while uploading, success once sent, failure with [failure] otherwise.
  final Status status;
  final Failure? failure;

  @override
  List<Object?> get props => [status, failure];

  @override
  String toString() => '${status.name}${failure ?? ''}';
}

/// Sends the application form.
class ApplyBloc extends Bloc<ApplySubmitted, ApplyState> {
  ApplyBloc({required this.submit}) : super(const ApplyState()) {
    on<ApplySubmitted>(_onSubmit, transformer: droppable());
  }

  final SubmitApplicationUsecase submit;

  Future<void> _onSubmit(ApplySubmitted event, Emitter<ApplyState> emit) async {
    emit(const ApplyState(status: Status.loading));
    final result = await submit(event.form);
    emit(
      result.fold(
        (failure) => ApplyState(status: Status.failure, failure: failure),
        (_) => const ApplyState(status: Status.success),
      ),
    );
  }
}
