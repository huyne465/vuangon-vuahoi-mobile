import '../../../../core/abstracts/base_remote_datasource.dart';
import '../models/revenue_model.dart';

class RevenueRemoteDataSource extends BaseRemoteDataSource {
  RevenueRemoteDataSource(super.dio);

  Future<RevenueModel> get(String storeId, String from, String to) => safeCall(
        () => dio.get('/store/$storeId/revenue', queryParameters: {'from': from, 'to': to}),
        (data) => RevenueModel.fromJson(data as Map<String, dynamic>),
      );
}
