import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../logging/app_logger.dart';

/// How this deployment works, from `GET /config`. Until it loads (or if it fails) payments read as off; the booking
/// flow follows the ticket's status anyway, so this only picks the wording on the booking button.
class AppConfig {
  AppConfig(this.dio);
  final Dio dio;

  /// True when the API holds bookings for online payment (PAYMENTS_MODE=sandbox).
  final paymentsOn = ValueNotifier<bool>(false);

  /// Ways to pay a booking (`paymentMethods`): `online` and/or `cash`. Old servers omit it: online only.
  final paymentMethods = ValueNotifier<List<String>>(const ['online']);

  /// The buyer may pick how to pay (both methods on offer).
  bool get canChoosePayment =>
      paymentMethods.value.contains('online') &&
      paymentMethods.value.contains('cash');

  /// False for servers that predate the choice (no `paymentMethods`, so online only): they get no `paymentMethod`.
  bool get sendsMethod => !(paymentMethods.value.length == 1 && paymentMethods.value.first == 'online');

  /// What a booking pays with when the buyer has no choice: cash when only cash is offered or payments are off.
  String get defaultMethod =>
      paymentMethods.value.length == 1 &&
              paymentMethods.value.first == 'cash' ||
          !paymentsOn.value
      ? 'cash'
      : 'online';

  Future<void> load() async {
    try {
      final res = await dio.get<Map<String, dynamic>>('/config');
      paymentsOn.value = res.data?['paymentsMode'] == 'sandbox';
      final methods = res.data?['paymentMethods'];
      paymentMethods.value = methods is List && methods.isNotEmpty
          ? [for (final m in methods) '$m']
          : const ['online'];
    } catch (e) {
      AppLogger.w(
        'Config',
        'GET /config failed; payments read as off',
        error: e,
      );
    }
  }
}
