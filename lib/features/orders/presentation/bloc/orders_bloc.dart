import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/store_orders.dart';
import '../../domain/usecases/get_store_orders_usecase.dart';

/// Load (or reload) today's orders of a store. A reload of the same store keeps the list on screen.
class OrdersRequested extends Equatable {
  const OrdersRequested(this.storeId);
  final String storeId;

  @override
  List<Object?> get props => [storeId];
}

class OrdersState extends Equatable {
  const OrdersState({
    this.status = Status.initial,
    this.storeId,
    this.orders,
    this.failure,
  });
  final Status status;
  final String? storeId;
  final StoreOrders? orders;
  final Failure? failure;

  /// The account is no longer a member of this store.
  bool get lostAccess => switch (failure) {
    ServerFailure(code: 'FORBIDDEN') => true,
    _ => false,
  };

  @override
  List<Object?> get props => [status, storeId, orders, failure];

  @override
  String toString() =>
      '${status.name}(${orders?.items.length ?? '-'} đơn${failure == null ? '' : ', $failure'})';
}

/// Today's orders of the selected store. Picking another store cancels the load still running.
class OrdersBloc extends Bloc<OrdersRequested, OrdersState> {
  OrdersBloc({required this.getOrders}) : super(const OrdersState()) {
    on<OrdersRequested>(_onRequested, transformer: restartable());
  }

  final GetStoreOrdersUsecase getOrders;

  Future<void> _onRequested(
    OrdersRequested event,
    Emitter<OrdersState> emit,
  ) async {
    final keep = state.storeId == event.storeId ? state.orders : null;
    emit(
      OrdersState(status: Status.loading, storeId: event.storeId, orders: keep),
    );
    final result = await getOrders(event.storeId);
    emit(
      result.fold(
        (failure) => OrdersState(
          status: Status.failure,
          storeId: event.storeId,
          orders: keep,
          failure: failure,
        ),
        (orders) => OrdersState(
          status: Status.success,
          storeId: event.storeId,
          orders: orders,
        ),
      ),
    );
  }
}
