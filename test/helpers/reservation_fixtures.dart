import 'package:dio/dio.dart';

import 'catalog_fixtures.dart';
import 'fake_http_adapter.dart';

/// One ticket as the API returns it. Pickup is [startsIn] from now (negative = already started),
/// so cancel and "upcoming" checks never depend on the day the tests run.
Map<String, dynamic> ticketJson({
  String id = 'res-1',
  String bagId = 'bag-1',
  String code = '7K3M9QXP',
  int quantity = 1,
  String status = 'reserved',
  Duration startsIn = const Duration(hours: 3),
  Duration? holdEndsIn,
}) {
  final bag = bagJson(id: bagId);
  final start = DateTime.now().toUtc().add(startsIn);
  return {
    'id': id,
    'code': code,
    'qrToken': status == 'reserved' ? 'qr-$id-0123456789abcdefghijklmnopqrstuvwxyz' : null,
    'status': status,
    'quantity': quantity,
    'unitPrice': bag['salePrice'],
    'totalPrice': (bag['salePrice'] as int) * quantity,
    'pickupStart': start.toIso8601String(),
    'pickupEnd': start.add(const Duration(hours: 2)).toIso8601String(),
    'createdAt': DateTime.now().toUtc().toIso8601String(),
    'holdExpiresAt': holdEndsIn == null ? null : DateTime.now().toUtc().add(holdEndsIn).toIso8601String(),
    'cancelledAt': status == 'cancelled' ? DateTime.now().toUtc().toIso8601String() : null,
    'pickedUpAt': status == 'picked_up' ? DateTime.now().toUtc().toIso8601String() : null,
    'pickedUpQuantity': status == 'picked_up' ? quantity : null,
    'bag': {'id': bag['id'], 'name': bag['name'], 'image': bag['image']},
    'store': bag['store'],
  };
}

/// The reservation endpoints, remembering what was booked and cancelled:
/// `POST /reservations` books (code 7K3M9QXP) or answers 409 [error];
/// `GET /me/reservations[/:id]`; `POST /me/reservations/:id/cancel` cancels or answers 409 [cancelError].
/// Anything else goes to [fallback].
Object? Function(RequestOptions options) fakeReservationsApi({
  String? error,
  String? cancelError,
  List<Map<String, dynamic>>? tickets,
  Object? Function(RequestOptions options)? fallback,
}) {
  final saved = [...?tickets];
  return (options) {
    final path = options.uri.pathSegments; // [reservations] or [me, reservations, id?, cancel?]
    if (options.method == 'POST' && options.path == '/reservations') {
      if (error != null) return FakeReply(409, {'code': error, 'message': error});
      final body = options.data as Map;
      final ticket = ticketJson(
        id: 'res-${saved.length + 1}',
        bagId: body['listingId'] as String,
        quantity: body['quantity'] as int,
      );
      saved.insert(0, ticket);
      return FakeReply(201, ticket);
    }
    if (path.length >= 2 && path[0] == 'me' && path[1] == 'reservations') {
      if (path.length == 2) return {'items': saved};
      final i = saved.indexWhere((t) => t['id'] == path[2]);
      if (i < 0) return const FakeReply(404, {'code': 'RESERVATION_NOT_FOUND', 'message': 'no such ticket'});
      if (path.length == 4 && options.method == 'POST') {
        if (cancelError != null) return FakeReply(409, {'code': cancelError, 'message': cancelError});
        saved[i] = {
          ...saved[i],
          'status': 'cancelled',
          'qrToken': null,
          'cancelledAt': DateTime.now().toUtc().toIso8601String(),
        };
      }
      return saved[i];
    }
    return fallback?.call(options);
  };
}
