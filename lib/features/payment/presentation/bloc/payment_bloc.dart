import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../reservations/domain/entities/reservation.dart';
import '../../../reservations/domain/usecases/reservation_usecases.dart';
import '../../domain/entities/checkout.dart';
import '../../domain/usecases/payment_usecases.dart';

sealed class PaymentEvent extends Equatable {
  const PaymentEvent();

  @override
  List<Object?> get props => [];
}

/// Opens (or reopens, to try again) the VNPay page.
class PaymentStarted extends PaymentEvent {
  const PaymentStarted();
}

/// The page reached the return URL: VNPay is done with the buyer.
class PaymentReturned extends PaymentEvent {
  const PaymentReturned();
}

enum PaymentPhase { checkingOut, paying, confirming, paid, notPaid, failed }

class PaymentState extends Equatable {
  const PaymentState({
    this.phase = PaymentPhase.checkingOut,
    this.checkout,
    this.ticket,
    this.failure,
  });
  final PaymentPhase phase;
  final Checkout? checkout;

  /// The ticket as the API last reported it (after confirming).
  final Reservation? ticket;
  final Failure? failure;

  @override
  List<Object?> get props => [phase, checkout, ticket, failure];

  @override
  String toString() =>
      '${phase.name}${ticket == null ? '' : '(${ticket!.status})'}${failure == null ? '' : '($failure)'}';
}

/// Pays for one held ticket. Only VNPay's server-to-server IPN changes the ticket, so after the page returns this
/// asks the API until the ticket is paid, lost, or [pollTimes] tries pass (the IPN can lag behind the buyer).
class PaymentBloc extends Bloc<PaymentEvent, PaymentState> {
  PaymentBloc({
    required this.checkout,
    required this.getTicket,
    required this.announceChanged,
    required this.reservationId,
    this.pollEvery = const Duration(seconds: 2),
    this.pollTimes = 15,
  }) : super(const PaymentState()) {
    on<PaymentStarted>(_onStarted, transformer: droppable());
    on<PaymentReturned>(_onReturned, transformer: droppable());
  }

  final CheckoutUsecase checkout;
  final GetReservationUsecase getTicket;
  final AnnounceReservationsChangedUsecase announceChanged;
  final String reservationId;
  final Duration pollEvery;
  final int pollTimes;

  Future<void> _onStarted(
    PaymentStarted event,
    Emitter<PaymentState> emit,
  ) async {
    emit(const PaymentState());
    final result = await checkout(reservationId);
    emit(
      result.fold(
        (failure) => PaymentState(phase: PaymentPhase.failed, failure: failure),
        (page) => PaymentState(phase: PaymentPhase.paying, checkout: page),
      ),
    );
  }

  Future<void> _onReturned(
    PaymentReturned event,
    Emitter<PaymentState> emit,
  ) async {
    if (state.phase != PaymentPhase.paying) return;
    emit(
      PaymentState(phase: PaymentPhase.confirming, checkout: state.checkout),
    );
    Reservation? last;
    for (var i = 0; i < pollTimes; i++) {
      if (i > 0) await Future<void>.delayed(pollEvery);
      final result = await getTicket(reservationId);
      final ticket = result.fold(
        (_) => null,
        (t) => t,
      ); // a failed check is just retried
      if (ticket == null) continue;
      last = ticket;
      if (ticket.isPendingPayment) continue;
      announceChanged(); // ticket lists and pickup reminders follow the new status
      emit(
        PaymentState(
          phase: ticket.isReserved ? PaymentPhase.paid : PaymentPhase.notPaid,
          ticket: ticket,
        ),
      );
      return;
    }
    emit(PaymentState(phase: PaymentPhase.notPaid, ticket: last));
  }
}
