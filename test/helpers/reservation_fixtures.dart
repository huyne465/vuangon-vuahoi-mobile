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
  Duration pickedUpAgo = Duration.zero,
  String? cancelledBy,
  String? cancelReason,
  Map<String, dynamic>? issue,
  String? paymentMethod,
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
    'pickedUpAt': status == 'picked_up' ? DateTime.now().toUtc().subtract(pickedUpAgo).toIso8601String() : null,
    'pickedUpQuantity': status == 'picked_up' ? quantity : null,
    'cancelledBy': cancelledBy,
    'cancelReason': cancelReason,
    'issue': issue,
    'paymentMethod': paymentMethod,
    'bag': {'id': bag['id'], 'name': bag['name'], 'image': bag['image']},
    'store': bag['store'],
  };
}

/// The reservation endpoints, remembering what was booked and cancelled:
/// Where the fake VNPay sends the buyer back.
const fakeReturnUrl = 'https://api.test/payments/vnpay/return';

/// `POST /reservations` books (code 7K3M9QXP) or answers 409 [error];
/// `GET /me/reservations[/:id]`; `POST /me/reservations/:id/cancel` cancels or answers 409 [cancelError];
/// `POST /me/reservations/:id/issue` records a pending report or answers [issueError].
/// [paymentMethods] is what `GET /config` offers (omitted: old server). With [payments] (PAYMENTS_MODE=sandbox): `GET /config` says so, bookings are `pending_payment` holds, and
/// `POST /payments/:id/checkout` returns a VNPay-like URL (or 409 [checkoutError]); when [paid], VNPay's IPN is
/// taken to arrive right away, so the ticket reads `reserved` from then on.
/// Anything else goes to [fallback].
Object? Function(RequestOptions options) fakeReservationsApi({
  String? error,
  String? cancelError,
  String? issueError,
  List<Map<String, dynamic>>? tickets,
  bool payments = false,
  List<String>? paymentMethods,
  bool paid = true,
  String? checkoutError,
  Object? Function(RequestOptions options)? fallback,
}) {
  final saved = [...?tickets];
  var checkouts = 0;
  return (options) {
    final path = options.uri.pathSegments; // [reservations] or [me, reservations, id?, cancel?]
    if (options.path == '/config') {
      return {'paymentsMode': payments ? 'sandbox' : 'off', 'holdMinutes': 5, 'paymentMethods': ?paymentMethods};
    }
    if (options.method == 'POST' && path.length == 3 && path[0] == 'payments' && path[2] == 'checkout') {
      if (checkoutError != null) return FakeReply(409, {'code': checkoutError, 'message': checkoutError});
      final i = saved.indexWhere((t) => t['id'] == path[1]);
      if (i < 0) return const FakeReply(404, {'code': 'RESERVATION_NOT_FOUND', 'message': 'no such ticket'});
      checkouts++;
      if (paid) saved[i] = {...saved[i], 'status': 'reserved', 'holdExpiresAt': null, 'qrToken': 'qr-${path[1]}-paid-0123456789abcdefghij'};
      return {
        'url': 'https://sandbox.test/pay?vnp_TxnRef=t$checkouts&vnp_ReturnUrl=${Uri.encodeQueryComponent(fakeReturnUrl)}',
        'txnRef': 't$checkouts',
        'expiresAt': DateTime.now().toUtc().add(const Duration(minutes: 5)).toIso8601String(),
      };
    }
    if (options.method == 'POST' && options.path == '/reservations') {
      if (error != null) return FakeReply(409, {'code': error, 'message': error});
      final body = options.data as Map;
      final method = body['paymentMethod'] as String?; // cash: reserved at once, no hold, no payment
      final hold = method == 'cash' ? false : payments;
      final ticket = ticketJson(
        id: 'res-${saved.length + 1}',
        bagId: body['listingId'] as String,
        quantity: body['quantity'] as int,
        status: hold ? 'pending_payment' : 'reserved',
        holdEndsIn: hold ? const Duration(minutes: 5) : null,
        paymentMethod: method,
      );
      saved.insert(0, ticket);
      return FakeReply(201, ticket);
    }
    if (path.length >= 2 && path[0] == 'me' && path[1] == 'reservations') {
      if (path.length == 2) return {'items': saved};
      final i = saved.indexWhere((t) => t['id'] == path[2]);
      if (i < 0) return const FakeReply(404, {'code': 'RESERVATION_NOT_FOUND', 'message': 'no such ticket'});
      if (path.length == 4 && options.method == 'POST' && path[3] == 'issue') {
        if (issueError != null) return FakeReply(issueError == 'PAYLOAD_TOO_LARGE' ? 413 : 409, {'code': issueError, 'message': issueError});
        saved[i] = {
          ...saved[i],
          'issue': {'status': 'pending', 'note': null},
        };
        return const FakeReply(201, {'id': 'issue-1', 'status': 'pending', 'description': 'x', 'createdAt': '2026-12-08T00:00:00.000Z'});
      }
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
