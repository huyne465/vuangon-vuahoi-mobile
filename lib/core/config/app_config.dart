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

  Future<void> load() async {
    try {
      final res = await dio.get<Map<String, dynamic>>('/config');
      paymentsOn.value = res.data?['paymentsMode'] == 'sandbox';
    } catch (e) {
      AppLogger.w('Config', 'GET /config failed; payments read as off', error: e);
    }
  }
}
