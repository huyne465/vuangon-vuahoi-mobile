import '../../../../core/abstracts/base_remote_datasource.dart';
import '../../domain/entities/bag_query.dart';
import '../models/bag_model.dart';

abstract class CatalogRemoteDataSource {
  Future<List<BagModel>> getBags(BagQuery query);
  Future<BagModel> getBag(String id);
}

class CatalogRemoteDataSourceImpl extends BaseRemoteDataSource implements CatalogRemoteDataSource {
  CatalogRemoteDataSourceImpl(super.dio);

  @override
  Future<List<BagModel>> getBags(BagQuery query) => safeCall(
        () => dio.get('/catalog/bags', queryParameters: {
          'category': ?query.category,
          'sort': ?switch (query.sort) {
            BagSort.soonest || BagSort.nearest => null, // the API's default order; nearest is sorted locally
            BagSort.priceAsc => 'price_asc',
            BagSort.priceDesc => 'price_desc',
          },
          if (query.q.isNotEmpty) 'q': query.q,
        }),
        (data) => [for (final item in (data as Map)['items'] as List) BagModel.fromJson(item as Map<String, dynamic>)],
      );

  @override
  Future<BagModel> getBag(String id) => safeCall(
        () => dio.get('/catalog/bags/$id'),
        (data) => BagModel.fromJson(data as Map<String, dynamic>),
      );
}
