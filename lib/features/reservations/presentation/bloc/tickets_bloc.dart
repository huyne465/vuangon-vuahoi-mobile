import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/abstracts/base_usecase.dart';
import '../../../../core/error/failures.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../auth/domain/usecases/auth_usecases.dart';
import '../../domain/entities/reservation.dart';
import '../../domain/usecases/reservation_usecases.dart';

sealed class TicketsEvent extends Equatable {
  const TicketsEvent();

  @override
  List<Object?> get props => [];
}

/// Follows sign-in and bookings for as long as the tab lives.
class TicketsStarted extends TicketsEvent {
  const TicketsStarted();
}

/// Anything that loads the list; the newest one wins.
sealed class TicketsLoadEvent extends TicketsEvent {
  const TicketsLoadEvent();
}

class TicketsSessionChanged extends TicketsLoadEvent {
  const TicketsSessionChanged(this.signedIn);
  final bool signedIn;

  @override
  List<Object?> get props => [signedIn];
}

/// Pull to refresh, retry, or a booking/cancel made in the app.
class TicketsRequested extends TicketsLoadEvent {
  const TicketsRequested();
}

class TicketsState extends Equatable {
  const TicketsState({this.signedIn, this.status = Status.initial, this.items, this.failure, this.rescued});

  /// Null until the session is known.
  final bool? signedIn;
  final Status status;
  final List<Reservation>? items;
  final Failure? failure;

  /// From `GET /me`; null until it loads (the rescued card stays hidden).
  final Rescued? rescued;

  @override
  List<Object?> get props => [signedIn, status, items, failure, rescued];

  @override
  String toString() =>
      '${signedIn == false ? 'signedOut' : status.name}(${items == null ? '-' : '${items!.length} vé'}${failure == null ? '' : ', $failure'})';
}

/// "Vé của tôi": the signed-in buyer's tickets, reloaded on sign-in and after every booking or cancel.
class TicketsBloc extends Bloc<TicketsEvent, TicketsState> {
  TicketsBloc({required this.watchSignedIn, required this.watchChanges, required this.getMine, required this.getMe})
      : super(const TicketsState()) {
    on<TicketsStarted>(_onStarted);
    on<TicketsLoadEvent>(_onLoad, transformer: restartable());
  }

  final WatchSignedInUsecase watchSignedIn;
  final WatchReservationChangesUsecase watchChanges;
  final GetMyReservationsUsecase getMine;
  final GetMeUsecase getMe;

  Future<void> _onStarted(TicketsStarted event, Emitter<TicketsState> emit) => Future.wait([
        emit.onEach<bool>(watchSignedIn(), onData: (signedIn) => add(TicketsSessionChanged(signedIn))),
        emit.onEach<void>(watchChanges(), onData: (_) => add(const TicketsRequested())),
      ]);

  Future<void> _onLoad(TicketsLoadEvent event, Emitter<TicketsState> emit) async {
    if (event case TicketsSessionChanged(signedIn: false)) return emit(const TicketsState(signedIn: false));
    if (event is TicketsRequested && state.signedIn != true) return;
    // A new session starts empty: one account never sees the previous one's tickets.
    final shown = event is TicketsSessionChanged ? null : state.items;
    final shownRescued = event is TicketsSessionChanged ? null : state.rescued;
    emit(TicketsState(signedIn: true, status: Status.loading, items: shown, rescued: shownRescued));
    // The rescued count is a bonus: if GET /me fails the tickets still show.
    final (result, me) = await (getMine(const NoParams()), getMe(const NoParams())).wait;
    final rescued = me.fold((_) => shownRescued, (me) => me.rescued);
    emit(result.fold(
      (failure) => TicketsState(signedIn: true, status: Status.failure, items: shown, failure: failure, rescued: rescued),
      (items) => TicketsState(signedIn: true, status: Status.success, items: items, rescued: rescued),
    ));
  }
}
