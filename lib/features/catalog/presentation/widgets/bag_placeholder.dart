import '../../domain/entities/bag.dart';

/// Sample data the skeleton is drawn from; never shown as text.
final placeholderBag = Bag(
  id: 'placeholder',
  name: 'Túi món ngon cuối ngày',
  description: 'Món còn lại trong ngày do quán chọn.',
  category: 'bakery',
  originalPrice: 70000,
  salePrice: 29000,
  quantityLeft: 5,
  pickupStart: DateTime(2026, 1, 1, 18),
  pickupEnd: DateTime(2026, 1, 1, 20),
  bookingClosesAt: DateTime(2026, 1, 1, 17, 45),
  imageMd: '',
  imageLg: '',
  store: const Store(id: 'placeholder', name: 'Quán ăn gần bạn', address: '42 Lê Thánh Tôn', district: 'Quận 1'),
);
