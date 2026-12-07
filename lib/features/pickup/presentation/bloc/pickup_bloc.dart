import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/pickup_check.dart';
import '../../domain/usecases/pickup_usecases.dart';

sealed class PickupEvent extends Equatable {
  const PickupEvent();

  @override
  List<Object?> get props => [];
}

/// A scanned or typed code. Carries a code, so it never goes into a log line (the observer logs the type only).
class PickupCodeSubmitted extends PickupEvent {
  const PickupCodeSubmitted(this.code);
  final String code;

  @override
  List<Object?> get props => [code];
}

class PickupConfirmed extends PickupEvent {
  const PickupConfirmed(this.quantity);
  final int quantity;

  @override
  List<Object?> get props => [quantity];
}

/// The result sheet was closed: ready for the next ticket.
class PickupReset extends PickupEvent {
  const PickupReset();
}

enum PickupPhase { idle, verifying, review, confirming, done }

class PickupBlocState extends Equatable {
  const PickupBlocState({this.phase = PickupPhase.idle, this.check, this.failure, this.confirmFailure});
  final PickupPhase phase;

  /// The ticket under review, or the confirmed one in [PickupPhase.done].
  final PickupCheck? check;

  /// Verify failed (not found at this store, offline, rate limited).
  final Failure? failure;

  /// Confirm failed; the sheet stays open and says why.
  final Failure? confirmFailure;

  @override
  List<Object?> get props => [phase, check, failure, confirmFailure];

  @override
  String toString() => '${phase.name}(${check?.state.name ?? '-'}${failure ?? confirmFailure ?? ''})';
}

/// One scanning session at one store. Ignores new codes while a ticket is open, and the same code twice in a row
/// within [repeatWindow] (a camera sees one QR dozens of times a second).
class PickupBloc extends Bloc<PickupEvent, PickupBlocState> {
  PickupBloc({
    required this.verify,
    required this.confirm,
    required this.storeId,
    this.repeatWindow = const Duration(seconds: 3),
  }) : super(const PickupBlocState()) {
    on<PickupCodeSubmitted>(_onCode, transformer: droppable());
    on<PickupConfirmed>(_onConfirm, transformer: droppable());
    on<PickupReset>((_, emit) {
      _lastCode = null; // the same ticket may be tapped again right after the sheet closes
      emit(const PickupBlocState());
    });
  }

  final VerifyPickupUsecase verify;
  final ConfirmPickupUsecase confirm;
  final String storeId;
  final Duration repeatWindow;
  String? _lastCode;
  DateTime? _lastAt;

  Future<void> _onCode(PickupCodeSubmitted event, Emitter<PickupBlocState> emit) async {
    if (state.phase != PickupPhase.idle) return;
    final code = event.code.trim();
    final now = DateTime.now();
    if (code == _lastCode && now.difference(_lastAt!) < repeatWindow) return;
    _lastCode = code;
    _lastAt = now;
    emit(const PickupBlocState(phase: PickupPhase.verifying));
    final result = await verify((storeId: storeId, code: code));
    emit(result.fold(
      (failure) {
        _lastCode = null; // a retry of the same code must go through
        return PickupBlocState(failure: failure);
      },
      (check) => PickupBlocState(phase: PickupPhase.review, check: check),
    ));
  }

  Future<void> _onConfirm(PickupConfirmed event, Emitter<PickupBlocState> emit) async {
    final check = state.check;
    if (state.phase != PickupPhase.review || check == null) return;
    emit(PickupBlocState(phase: PickupPhase.confirming, check: check));
    final result = await confirm((storeId: storeId, id: check.ticket.id, quantity: event.quantity));
    if (state.phase != PickupPhase.confirming) return; // the sheet was closed meanwhile
    emit(result.fold(
      (failure) => PickupBlocState(phase: PickupPhase.review, check: check, confirmFailure: failure),
      (done) => PickupBlocState(phase: PickupPhase.done, check: done),
    ));
  }
}
