import 'package:dio/dio.dart';

import '../../../../core/abstracts/base_remote_datasource.dart';
import '../models/reservation_model.dart';

/// Bookings on our API. The token comes from AuthInterceptor.
class ReservationRemoteDataSource extends BaseRemoteDataSource {
  ReservationRemoteDataSource(super.dio);

  /// 201 for a new booking, 200 when [idempotencyKey] already booked: same body either way.
  Future<ReservationModel> reserve(String listingId, int quantity, String idempotencyKey) => safeCall(
        () => dio.post(
          '/reservations',
          data: {'listingId': listingId, 'quantity': quantity},
          options: Options(headers: {'Idempotency-Key': idempotencyKey}),
        ),
        (data) => ReservationModel.fromJson(data as Map<String, dynamic>),
      );
}
