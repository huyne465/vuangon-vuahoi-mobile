import 'package:dio/dio.dart';

import 'catalog_fixtures.dart';
import 'fake_http_adapter.dart';

/// `POST /reservations` as the API answers it: a ticket for the requested bag and
/// quantity (code 7K3M9QXP), or a 409 with [error] (STOCK_UNAVAILABLE, ...).
/// Anything else goes to [fallback].
Object? Function(RequestOptions options) fakeReservationsApi({
  String? error,
  Object? Function(RequestOptions options)? fallback,
}) =>
    (options) {
      if (options.path != '/reservations' || options.method != 'POST') return fallback?.call(options);
      if (error != null) return FakeReply(409, {'code': error, 'message': error});
      final body = options.data as Map;
      final bag = bagJson(id: body['listingId'] as String);
      final quantity = body['quantity'] as int;
      return FakeReply(201, {
        'id': 'res-1',
        'code': '7K3M9QXP',
        'status': 'reserved',
        'quantity': quantity,
        'unitPrice': bag['salePrice'],
        'totalPrice': (bag['salePrice'] as int) * quantity,
        'pickupStart': bag['pickupStart'],
        'pickupEnd': bag['pickupEnd'],
        'createdAt': '2026-12-07T10:00:00.000Z',
        'bag': {'id': bag['id'], 'name': bag['name'], 'image': bag['image']},
        'store': bag['store'],
      });
    };
