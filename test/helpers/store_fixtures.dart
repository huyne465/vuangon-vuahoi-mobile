import 'package:dio/dio.dart';

import 'fake_http_adapter.dart';

Map<String, Object?> membershipJson({String id = 'store-1', String name = 'Tiệm Bánh Nắng', String role = 'owner'}) =>
    {'id': id, 'slug': 'tiem-banh-nang', 'name': name, 'role': role};

/// `GET /store/:id` for the stores in [byId] (id to JSON); [forbidden] ids answer 403.
Object? Function(RequestOptions options) fakeStoreApi({
  Map<String, Map<String, Object?>> byId = const {},
  Set<String> forbidden = const {},
  Object? Function(RequestOptions options)? fallback,
}) =>
    (options) {
      final id = RegExp(r'^/store/([^/]+)$').firstMatch(options.path)?.group(1);
      if (id == null) return fallback?.call(options);
      if (forbidden.contains(id) || !byId.containsKey(id)) {
        return const FakeReply(403, {'code': 'FORBIDDEN', 'message': 'not a member of this store'});
      }
      return byId[id];
    };

Map<String, Object?> storeJson({
  String id = 'store-1',
  String name = 'Tiệm Bánh Nắng',
  String role = 'owner',
}) =>
    {
      'id': id,
      'slug': 'tiem-banh-nang',
      'name': name,
      'address': '12 Lê Lợi',
      'district': 'Quận 1',
      'status': 'ACTIVE',
      'role': role,
    };
