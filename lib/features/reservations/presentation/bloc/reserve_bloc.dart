import 'dart:math';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/reservation.dart';
import '../../domain/usecases/reservation_usecases.dart';

class ReserveSubmitted extends Equatable {
  const ReserveSubmitted(this.quantity, {this.paymentMethod});
  final int quantity;

  /// `online` or `cash`; null lets the server pick its default.
  final String? paymentMethod;

  @override
  List<Object?> get props => [quantity, paymentMethod];
}

class ReserveState extends Equatable {
  const ReserveState({this.status = Status.initial, this.reservation, this.failure});
  final Status status;
  final Reservation? reservation;
  final Failure? failure;

  @override
  List<Object?> get props => [status, reservation, failure];

  @override
  String toString() => '${status.name}(${reservation?.id ?? ''}${failure ?? ''})';
}

/// Books one bag listing. Every attempt until one succeeds carries the same Idempotency-Key,
/// so a retry after a lost response returns that booking instead of making a second one.
class ReserveBloc extends Bloc<ReserveSubmitted, ReserveState> {
  ReserveBloc({required this.reserveBag, required this.listingId}) : super(const ReserveState()) {
    on<ReserveSubmitted>(_onSubmitted, transformer: droppable()); // a double tap sends once
  }

  final ReserveBagUsecase reserveBag;
  final String listingId;
  String _key = _uuidV4();

  Future<void> _onSubmitted(ReserveSubmitted event, Emitter<ReserveState> emit) async {
    emit(const ReserveState(status: Status.loading));
    final result = await reserveBag((listingId: listingId, quantity: event.quantity, idempotencyKey: _key, paymentMethod: event.paymentMethod));
    result.fold(
      (failure) => emit(ReserveState(status: Status.failure, failure: failure)),
      (reservation) {
        _key = _uuidV4(); // booked: the next booking is a new one
        emit(ReserveState(status: Status.success, reservation: reservation));
      },
    );
  }
}

final _random = Random.secure();

/// Random (version 4) UUID, e.g. 0f8fad5b-d9cb-469f-a165-70867728950e.
String _uuidV4() {
  final b = List<int>.generate(16, (_) => _random.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final hex = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
