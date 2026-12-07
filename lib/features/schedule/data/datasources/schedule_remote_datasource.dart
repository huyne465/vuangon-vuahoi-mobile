import '../../../../core/abstracts/base_remote_datasource.dart';
import '../../domain/entities/listing.dart';
import '../models/listing_model.dart';

class ScheduleRemoteDataSource extends BaseRemoteDataSource {
  ScheduleRemoteDataSource(super.dio);

  ListingModel _one(dynamic data) => ListingModel.fromJson(data as Map<String, dynamic>);
  ScheduleDay _day(dynamic data) => ListingModel.dayFromJson(data as Map<String, dynamic>);

  Future<ScheduleDay> day(String storeId, String date) =>
      safeCall(() => dio.get('/store/$storeId/listings', queryParameters: {'date': date}), _day);

  Future<ListingModel> add(String storeId, String date, ListingDraft d) => safeCall(
    () => dio.post(
      '/store/$storeId/listings',
      data: {
        'templateId': d.templateId,
        'date': date,
        'quantity': d.quantity,
        'pickupStart': d.pickupStart,
        'pickupEnd': d.pickupEnd,
      },
    ),
    _one,
  );

  Future<ListingModel> update(String storeId, String id, Map<String, Object> changes) =>
      safeCall(() => dio.patch('/store/$storeId/listings/$id', data: changes), _one);

  Future<ListingModel> setPaused(String storeId, String id, bool paused) =>
      safeCall(() => dio.post('/store/$storeId/listings/$id/${paused ? 'pause' : 'resume'}'), _one);

  Future<ScheduleDay> copy(String storeId, String to) =>
      safeCall(() => dio.post('/store/$storeId/listings/copy', data: {'to': to}), _day);
}
