import '../../../../core/abstracts/base_remote_datasource.dart';
import '../models/checkout_model.dart';

/// Online payment on our API. The token comes from AuthInterceptor.
class PaymentRemoteDataSource extends BaseRemoteDataSource {
  PaymentRemoteDataSource(super.dio);

  Future<CheckoutModel> checkout(String reservationId) => safeCall(
    () => dio.post('/payments/$reservationId/checkout'),
    (data) => CheckoutModel.fromJson(data as Map<String, dynamic>),
  );
}
