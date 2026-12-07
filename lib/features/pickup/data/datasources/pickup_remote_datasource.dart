import '../../../../core/abstracts/base_remote_datasource.dart';
import '../../domain/entities/pickup_check.dart';
import '../models/pickup_model.dart';

class PickupRemoteDataSource extends BaseRemoteDataSource {
  PickupRemoteDataSource(super.dio);

  Future<PickupCheck> verify(String storeId, String code) => safeCall(
        () => dio.post('/store/$storeId/pickups/verify', data: {'code': code}),
        (data) => pickupCheckFromJson(data as Map<String, dynamic>),
      );

  Future<PickupCheck> confirm(String storeId, String id, int quantity) => safeCall(
        () => dio.post('/store/$storeId/pickups/$id/confirm', data: {'quantity': quantity}),
        (data) => pickupCheckFromJson(data as Map<String, dynamic>),
      );
}
