import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/store_info.dart';
import '../../domain/usecases/get_store_usecase.dart';

class StoreRequested extends Equatable {
  const StoreRequested(this.storeId);
  final String storeId;

  @override
  List<Object?> get props => [storeId];
}

class StoreState extends Equatable {
  const StoreState({this.status = Status.initial, this.store, this.failure});
  final Status status;
  final StoreInfo? store;
  final Failure? failure;

  /// The account is no longer a member of this store.
  bool get lostAccess => switch (failure) { ServerFailure(code: 'FORBIDDEN') => true, _ => false };

  @override
  List<Object?> get props => [status, store, failure];

  @override
  String toString() => '${status.name}(${store?.id ?? '-'}${failure == null ? '' : ', $failure'})';
}

/// The selected store's card. Picking another store cancels the load still running.
class StoreBloc extends Bloc<StoreRequested, StoreState> {
  StoreBloc({required this.getStore}) : super(const StoreState()) {
    on<StoreRequested>(_onRequested, transformer: restartable());
  }

  final GetStoreUsecase getStore;

  Future<void> _onRequested(StoreRequested event, Emitter<StoreState> emit) async {
    emit(const StoreState(status: Status.loading));
    final result = await getStore(event.storeId);
    emit(result.fold(
      (failure) => StoreState(status: Status.failure, failure: failure),
      (store) => StoreState(status: Status.success, store: store),
    ));
  }
}
