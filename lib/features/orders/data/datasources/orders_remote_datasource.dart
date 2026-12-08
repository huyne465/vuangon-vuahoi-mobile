import '../../../../core/abstracts/base_remote_datasource.dart';
import '../../domain/entities/store_orders.dart';
import '../models/store_orders_model.dart';

class OrdersRemoteDataSource extends BaseRemoteDataSource {
  OrdersRemoteDataSource(super.dio);

  Future<void> cancel(String storeId, String id, CancelReason reason, String? note) =>
      safeCall(
        () => dio.post(
          '/store/$storeId/reservations/$id/cancel',
          data: {'reason': reason.wire, 'note': ?note},
        ),
        (_) {},
      );

  /// No date: the server answers for today in Vietnam.
  Future<StoreOrders> today(String storeId) => safeCall(
    () => dio.get('/store/$storeId/reservations'),
    (data) => storeOrdersFromJson(data as Map<String, dynamic>),
  );
}
