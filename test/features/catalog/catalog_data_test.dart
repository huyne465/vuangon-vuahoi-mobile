import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/core/di/injection.dart';
import 'package:vuangon_vuahoi/core/error/failures.dart';
import 'package:vuangon_vuahoi/features/catalog/data/models/bag_model.dart';
import 'package:vuangon_vuahoi/features/catalog/domain/entities/bag_query.dart';
import 'package:vuangon_vuahoi/features/catalog/domain/usecases/get_bag_usecase.dart';
import 'package:vuangon_vuahoi/features/catalog/domain/usecases/get_bags_usecase.dart';

import '../../helpers/catalog_fixtures.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/test_di.dart';

void main() {
  group('BagModel.fromJson', () {
    test('reads the API shape', () {
      final bag = BagModel.fromJson(bagJson());

      expect(bag.name, 'Túi bánh mì cuối ngày');
      expect(bag.store.name, 'Lò Bánh Mây Chiều');
      expect(bag.store.fullAddress, '42 Lê Thánh Tôn, Phường Sài Gòn, Quận 1');
      expect(bag.pickupStart, DateTime.parse('2026-12-07T12:00:00.000Z'));
      expect(bag.imageMd, 'https://cdn.test/bag-1/md.webp');
      expect(bag.discountPercent, 59);
    });

    test('list items are bookable; the detail says so explicitly', () {
      expect(BagModel.fromJson(bagJson()).available, isTrue);
      expect(BagModel.fromJson(bagJson(available: false)).available, isFalse);
    });
  });

  group('GetBagsUsecase', () {
    test("sends the filters as query parameters and returns today's bags", () async {
      final api = await useFakeApi((_) => {'date': '2026-12-07', 'items': [bagJson()]});

      final result = await sl<GetBagsUsecase>()(const BagQuery(category: 'bakery', sort: BagSort.priceAsc, q: 'banh mi'));

      expect(api.last.uri.path, '/catalog/bags');
      expect(api.last.uri.queryParameters, {'category': 'bakery', 'sort': 'price_asc', 'q': 'banh mi'});
      expect(result.getOrElse(() => []).single.id, 'bag-1');
    });

    test('the default query sends no parameters', () async {
      final api = await useFakeApi((_) => {'date': '2026-12-07', 'items': []});

      await sl<GetBagsUsecase>()(const BagQuery(q: ''));

      expect(api.last.uri.queryParameters, isEmpty);
    });

    test('no connection is a NetworkFailure', () async {
      final api = await useFakeApi();
      api.offline = true;

      final result = await sl<GetBagsUsecase>()(const BagQuery());

      expect(result.fold((f) => f, (_) => null), isA<NetworkFailure>());
    });
  });

  group('GetBagUsecase', () {
    test('fetches one bag by id', () async {
      final api = await useFakeApi((_) => bagJson(available: true));

      final result = await sl<GetBagUsecase>()('bag-1');

      expect(api.last.uri.path, '/catalog/bags/bag-1');
      expect(result.isRight(), isTrue);
    });

    test('a bag that is gone is a ServerFailure with code NOT_FOUND', () async {
      await useFakeApi((_) => const FakeReply(404, {'code': 'NOT_FOUND', 'message': 'bag not found'}));

      final result = await sl<GetBagUsecase>()('gone');

      expect(result.fold((f) => f, (_) => null), isA<ServerFailure>().having((f) => f.code, 'code', 'NOT_FOUND'));
    });
  });
}
