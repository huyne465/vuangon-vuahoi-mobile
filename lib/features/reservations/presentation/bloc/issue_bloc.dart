import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/media/photo_picker.dart';
import '../../domain/usecases/reservation_usecases.dart';

class IssueSubmitted extends Equatable {
  const IssueSubmitted(this.photo, this.description);
  final PickedPhoto photo;
  final String description;

  @override
  List<Object?> get props => [photo.name, photo.bytes.length, description];
}

class IssueState extends Equatable {
  const IssueState({this.status = Status.initial, this.failure});

  /// loading while uploading, success once sent, failure with [failure] otherwise.
  final Status status;
  final Failure? failure;

  @override
  List<Object?> get props => [status, failure];

  @override
  String toString() => '${status.name}${failure ?? ''}';
}

/// Sends one problem report (photo + description) for a picked-up ticket.
class IssueBloc extends Bloc<IssueSubmitted, IssueState> {
  IssueBloc({required this.report, required this.id}) : super(const IssueState()) {
    on<IssueSubmitted>(_onSubmit, transformer: droppable());
  }

  final ReportIssueUsecase report;
  final String id;

  Future<void> _onSubmit(IssueSubmitted event, Emitter<IssueState> emit) async {
    emit(const IssueState(status: Status.loading));
    final result = await report((id: id, photo: event.photo, description: event.description));
    emit(result.fold(
      (failure) => IssueState(status: Status.failure, failure: failure),
      (_) => const IssueState(status: Status.success),
    ));
  }
}
