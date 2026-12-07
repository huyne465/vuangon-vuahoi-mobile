import 'package:equatable/equatable.dart';

/// A VNPay payment page for one held ticket.
class Checkout extends Equatable {
  const Checkout({
    required this.url,
    required this.returnUrl,
    required this.expiresAt,
  });

  /// The signed VNPay page to open.
  final String url;

  /// Where VNPay sends the buyer back; the app closes the page when it gets there.
  final String returnUrl;

  /// The hold's end: the page stops accepting payment then.
  final DateTime expiresAt;

  @override
  List<Object?> get props => [url, returnUrl, expiresAt];

  @override
  String toString() => 'Checkout'; // the URL carries a signature: keep it out of logs
}
