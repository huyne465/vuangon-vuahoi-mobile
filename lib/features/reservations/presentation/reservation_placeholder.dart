import '../../catalog/presentation/widgets/bag_placeholder.dart';
import '../domain/entities/reservation.dart';

/// Sample data the skeleton is drawn from; never shown as text. Pickup is far
/// in the future so the card draws its "held" look and the cancel button.
final placeholderTicket = Reservation(
  id: 'placeholder',
  code: 'XXXXXXXX',
  qrToken: 'placeholder',
  status: 'reserved',
  quantity: 1,
  unitPrice: 29000,
  totalPrice: 29000,
  pickupStart: DateTime(2100, 1, 1, 18),
  pickupEnd: DateTime(2100, 1, 1, 20),
  bagId: 'placeholder',
  bagName: placeholderBag.name,
  imageMd: '',
  store: placeholderBag.store,
);
