import 'package:equatable/equatable.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/bag.dart';
import '../../domain/entities/bag_query.dart';

class DiscoverState extends Equatable {
  const DiscoverState({this.status = Status.initial, this.query = const BagQuery(), this.bags, this.failure});

  final Status status;

  /// The query the bags on screen (or in flight) belong to.
  final BagQuery query;

  /// Null until the first answer; kept while reloading and after a failed reload.
  final List<Bag>? bags;
  final Failure? failure;

  @override
  List<Object?> get props => [status, query, bags, failure];

  // Short on purpose: AppBlocObserver prints one line per change.
  @override
  String toString() => '${status.name}(${bags == null ? '-' : '${bags!.length} túi'}, $query${failure == null ? '' : ', $failure'})';
}
