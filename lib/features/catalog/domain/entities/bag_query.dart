import 'package:equatable/equatable.dart';

enum BagSort { soonest, priceAsc, priceDesc }

/// What the buyer is looking for on the Discover tab.
class BagQuery extends Equatable {
  const BagQuery({this.category, this.sort = BagSort.soonest, this.q = ''});

  /// Null means every category.
  final String? category;
  final BagSort sort;

  /// Free-text search over bag, store and district names; empty means none.
  final String q;

  bool get isFiltered => category != null || sort != BagSort.soonest || q.isNotEmpty;

  @override
  List<Object?> get props => [category, sort, q];

  @override
  String toString() => 'BagQuery(${category ?? 'all'}, ${sort.name}${q.isEmpty ? '' : ', "$q"'})';
}
