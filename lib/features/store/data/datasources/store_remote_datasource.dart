import '../../../../core/abstracts/base_remote_datasource.dart';
import '../models/store_model.dart';

/// The seller side of our API. The token comes from AuthInterceptor.
class StoreRemoteDataSource extends BaseRemoteDataSource {
  StoreRemoteDataSource(super.dio);

  Future<StoreModel> getStore(String storeId) =>
      safeCall(() => dio.get('/store/$storeId'), (data) => StoreModel.fromJson(data as Map<String, dynamic>));
}
