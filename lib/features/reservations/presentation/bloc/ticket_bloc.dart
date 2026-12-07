import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/reservation.dart';
import '../../domain/usecases/reservation_usecases.dart';

sealed class TicketEvent extends Equatable {
  const TicketEvent();

  @override
  List<Object?> get props => [];
}

class TicketRequested extends TicketEvent {
  const TicketRequested();
}

class TicketCancelRequested extends TicketEvent {
  const TicketCancelRequested();
}

class TicketState extends Equatable {
  const TicketState({
    this.status = Status.initial,
    this.reservation,
    this.failure,
    this.cancelling = false,
    this.cancelFailure,
  });

  /// Loading the ticket; [reservation] stays on screen while it refreshes.
  final Status status;
  final Reservation? reservation;
  final Failure? failure;
  final bool cancelling;
  final Failure? cancelFailure;

  /// Not this buyer's ticket, or no longer there.
  bool get isGone => switch (failure) { ServerFailure(code: 'RESERVATION_NOT_FOUND') => true, _ => false };

  @override
  List<Object?> get props => [status, reservation, failure, cancelling, cancelFailure];

  @override
  String toString() =>
      '${status.name}(${reservation == null ? '-' : '${reservation!.id} ${reservation!.status}'}'
      '${cancelling ? ', cancelling' : ''}${failure ?? cancelFailure ?? ''})';
}

/// One ticket: shown from [initial] at once, refreshed from the API, cancellable before pickup.
class TicketBloc extends Bloc<TicketEvent, TicketState> {
  TicketBloc({required this.getOne, required this.cancel, required this.id, Reservation? initial})
      : super(TicketState(reservation: initial)) {
    on<TicketRequested>(_onRequested, transformer: droppable());
    on<TicketCancelRequested>(_onCancel, transformer: droppable());
  }

  final GetReservationUsecase getOne;
  final CancelReservationUsecase cancel;
  final String id;

  Future<void> _onRequested(TicketRequested event, Emitter<TicketState> emit) async {
    emit(TicketState(status: Status.loading, reservation: state.reservation));
    final result = await getOne(id);
    emit(result.fold(
      (failure) => TicketState(status: Status.failure, reservation: state.reservation, failure: failure),
      (reservation) => TicketState(status: Status.success, reservation: reservation),
    ));
  }

  Future<void> _onCancel(TicketCancelRequested event, Emitter<TicketState> emit) async {
    emit(TicketState(status: state.status, reservation: state.reservation, cancelling: true));
    final result = await cancel(id);
    emit(result.fold(
      (failure) => TicketState(status: state.status, reservation: state.reservation, cancelFailure: failure),
      (reservation) => TicketState(status: Status.success, reservation: reservation),
    ));
  }
}
