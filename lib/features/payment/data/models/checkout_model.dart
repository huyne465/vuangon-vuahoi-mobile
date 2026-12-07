import '../../domain/entities/checkout.dart';

/// [Checkout] as `POST /payments/:id/checkout` returns it. The return URL is read from the signed URL itself,
/// so the app always watches for exactly the address VNPay was told to use.
class CheckoutModel extends Checkout {
  const CheckoutModel({
    required super.url,
    required super.returnUrl,
    required super.expiresAt,
  });

  factory CheckoutModel.fromJson(Map<String, dynamic> j) {
    final url = j['url'] as String;
    return CheckoutModel(
      url: url,
      returnUrl: Uri.parse(url).queryParameters['vnp_ReturnUrl'] ?? '',
      expiresAt: DateTime.parse(j['expiresAt'] as String),
    );
  }
}
