import 'package:dio/dio.dart';

import 'auth_fixtures.dart';
import 'catalog_fixtures.dart';
import 'fake_http_adapter.dart';
import 'store_fixtures.dart';

Map<String, Object?> applicationJson({
  String status = 'pending',
  String name = 'Tiệm Bánh Nắng',
  String? adminNote,
  String? storeId,
}) => {
  'id': 'app-1',
  'status': status,
  'name': name,
  'category': 'bakery',
  'address': '12 Lê Lợi',
  'district': 'Quận 1',
  'phone': '0912345678',
  'description': null,
  'taxCode': '0312345678',
  'photoUrls': <String>[],
  'adminNote': adminNote,
  'storeId': storeId,
  'createdAt': '2026-12-08T03:00:00.000Z',
  'reviewedAt': null,
};

/// `/me`, the store-application endpoints and (once approved) the store, all in memory.
/// Set [application] to what `latest` answers, [submitError] to refuse the next POST with that 409 code,
/// and call [approve] to make the account a store owner.
class FakeSellerApi {
  FakeSellerApi({this.application, this.stores = const []});
  Map<String, Object?>? application;
  List<Map<String, Object?>> stores;
  String? submitError;

  void approve() {
    application = applicationJson(status: 'approved', storeId: 'store-1');
    stores = [membershipJson()];
  }

  Object? call(RequestOptions options) {
    if (options.path == '/me/store-applications/latest') {
      return {'application': application};
    }
    if (options.path == '/me/store-applications' && options.method == 'POST') {
      if (submitError case final code?) {
        return FakeReply(409, {'code': code, 'message': code});
      }
      final form = options.data as FormData;
      final fields = {for (final e in form.fields) e.key: e.value};
      return FakeReply(
        201,
        application = applicationJson(name: fields['name']!),
      );
    }
    return fakeMeApi(
      profile: const {'fullName': 'Nguyễn Văn An', 'phone': '+84912345678'},
      stores: stores,
      fallback: fakeStoreApi(
        byId: {'store-1': storeJson()},
        fallback: fakeCatalogApi([]),
      ),
    )(options);
  }
}
