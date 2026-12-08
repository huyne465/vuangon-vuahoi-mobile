import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/abstracts/base_usecase.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/store_application.dart';
import '../../domain/usecases/application_usecases.dart';

/// (Re)loads the user's latest application.
class ApplicationRequested {
  const ApplicationRequested();
}

class ApplicationState extends Equatable {
  const ApplicationState({
    this.status = Status.initial,
    this.application,
    this.failure,
  });
  final Status status;

  /// Null before the first answer, or when the user never applied (then [status] is success).
  final StoreApplication? application;
  final Failure? failure;

  @override
  List<Object?> get props => [status, application, failure];

  @override
  String toString() => '${status.name}(${application?.status}${failure ?? ''})';
}

/// The latest application, for the account entry and the status screen.
class ApplicationBloc extends Bloc<ApplicationRequested, ApplicationState> {
  ApplicationBloc({required this.getLatest}) : super(const ApplicationState()) {
    on<ApplicationRequested>(_onRequested, transformer: restartable());
  }

  final GetLatestApplicationUsecase getLatest;

  Future<void> _onRequested(
    ApplicationRequested event,
    Emitter<ApplicationState> emit,
  ) async {
    // Keep what we have on screen while it reloads.
    emit(
      ApplicationState(status: Status.loading, application: state.application),
    );
    final result = await getLatest(const NoParams());
    emit(
      result.fold(
        (failure) => ApplicationState(
          status: Status.failure,
          application: state.application,
          failure: failure,
        ),
        (application) =>
            ApplicationState(status: Status.success, application: application),
      ),
    );
  }
}
