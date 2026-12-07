import '../domain/entities/bag_query.dart';

/// Vietnamese labels for the backend's category keys, in filter-sheet order.
const categoryLabels = {
  'bakery': 'Bánh',
  'dinner': 'Bữa tối',
  'vegetarian': 'Món chay',
  'cafe': 'Cà phê',
  'convenience': 'Tiện lợi',
};

extension BagSortLabel on BagSort {
  String get label => switch (this) {
        BagSort.soonest => 'Giờ nhận sớm nhất',
        BagSort.priceAsc => 'Giá thấp đến cao',
        BagSort.priceDesc => 'Giá cao đến thấp',
        BagSort.nearest => 'Gần tôi',
      };
}
