import 'package:equatable/equatable.dart';

/// [nearest] is sorted on the phone (the server never sees the location).
enum BagSort { soonest, priceAsc, priceDesc, nearest }

/// What the buyer is looking for on the Discover tab.
class BagQuery extends Equatable {
  const BagQuery({this.category, this.sort = BagSort.soonest, this.q = ''});

  /// Null means every category.
  final String? category;
  final BagSort sort;

  /// Free-text search over bag, store and district names; empty means none.
  final String q;

  /// Category or sort picked in the filter sheet (search text not included).
  bool get hasFilters => category != null || sort != BagSort.soonest;

  @override
  List<Object?> get props => [category, sort, q];

  @override
  String toString() => 'BagQuery(${category ?? 'all'}, ${sort.name}${q.isEmpty ? '' : ', "$q"'})';
}
