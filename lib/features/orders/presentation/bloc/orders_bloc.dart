import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/store_orders.dart';
import '../../domain/usecases/cancel_order_usecase.dart';
import '../../domain/usecases/get_store_orders_usecase.dart';

/// Load (or reload) today's orders of a store. A reload of the same store keeps the list on screen.
sealed class OrdersEvent extends Equatable {
  const OrdersEvent();
}

class OrdersRequested extends OrdersEvent {
  const OrdersRequested(this.storeId);
  final String storeId;

  @override
  List<Object?> get props => [storeId];
}

/// The owner cancels a waiting ticket. On success the list reloads.
class OrderCancelRequested extends OrdersEvent {
  const OrderCancelRequested(this.id, this.reason, [this.note]);
  final String id;
  final CancelReason reason;
  final String? note;

  @override
  List<Object?> get props => [id, reason, note];
}

class OrdersState extends Equatable {
  const OrdersState({
    this.status = Status.initial,
    this.storeId,
    this.orders,
    this.failure,
    this.cancelStatus = Status.initial,
    this.cancelFailure,
  });
  final Status status;
  final String? storeId;
  final StoreOrders? orders;
  final Failure? failure;

  /// The last cancel: loading, success (the list is already reloaded) or failure.
  final Status cancelStatus;
  final Failure? cancelFailure;

  OrdersState withCancel(Status status, [Failure? failure]) => OrdersState(
    status: this.status,
    storeId: storeId,
    orders: orders,
    failure: this.failure,
    cancelStatus: status,
    cancelFailure: failure,
  );

  /// The account is no longer a member of this store.
  bool get lostAccess => switch (failure) {
    ServerFailure(code: 'FORBIDDEN') => true,
    _ => false,
  };

  @override
  List<Object?> get props => [status, storeId, orders, failure, cancelStatus, cancelFailure];

  @override
  String toString() =>
      '${status.name}(${orders?.items.length ?? '-'} đơn${failure == null ? '' : ', $failure'})';
}

/// Today's orders of the selected store. Picking another store cancels the load still running.
class OrdersBloc extends Bloc<OrdersEvent, OrdersState> {
  OrdersBloc({required this.getOrders, required this.cancelOrder})
    : super(const OrdersState()) {
    on<OrdersRequested>(_onRequested, transformer: restartable());
    on<OrderCancelRequested>(_onCancel, transformer: droppable());
  }

  final GetStoreOrdersUsecase getOrders;
  final CancelOrderUsecase cancelOrder;

  Future<void> _onCancel(
    OrderCancelRequested event,
    Emitter<OrdersState> emit,
  ) async {
    final storeId = state.storeId;
    if (storeId == null) return;
    emit(state.withCancel(Status.loading));
    final result = await cancelOrder((
      storeId: storeId,
      id: event.id,
      reason: event.reason,
      note: event.note,
    ));
    if (result.isLeft()) {
      emit(state.withCancel(Status.failure, result.fold((f) => f, (_) => null)));
      return;
    }
    // The cancel went through; a failed reload keeps the old list (shown as stale).
    final fresh = await getOrders(storeId);
    emit(
      fresh.fold(
        (failure) => OrdersState(
          status: Status.failure,
          storeId: storeId,
          orders: state.orders,
          failure: failure,
          cancelStatus: Status.success,
        ),
        (orders) => OrdersState(
          status: Status.success,
          storeId: storeId,
          orders: orders,
          cancelStatus: Status.success,
        ),
      ),
    );
  }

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
