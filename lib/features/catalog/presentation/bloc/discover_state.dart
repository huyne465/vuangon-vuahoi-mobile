import 'package:equatable/equatable.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/location/device_location.dart';
import '../../../../core/location/geo.dart';
import '../../domain/entities/bag.dart';
import '../../domain/entities/bag_query.dart';

class DiscoverState extends Equatable {
  const DiscoverState({
    this.status = Status.initial,
    this.query = const BagQuery(),
    this.bags,
    this.failure,
    this.position,
    this.locationProblem,
  });

  final Status status;

  /// The query the bags on screen (or in flight) belong to.
  final BagQuery query;

  /// Null until the first answer; kept while reloading and after a failed reload.
  final List<Bag>? bags;
  final Failure? failure;

  /// Where the phone is, once asked for (distance sort or map). Stays on the phone.
  final GeoPoint? position;

  /// Why [position] is unknown after asking; null if never asked or it worked.
  final LocationProblem? locationProblem;

  DiscoverState copyWith({
    Status? status,
    BagQuery? query,
    List<Bag>? bags,
    Failure? failure,
    bool clearFailure = false,
    GeoPoint? position,
    LocationProblem? locationProblem,
    bool clearLocationProblem = false,
  }) =>
      DiscoverState(
        status: status ?? this.status,
        query: query ?? this.query,
        bags: bags ?? this.bags,
        failure: clearFailure ? null : failure ?? this.failure,
        position: position ?? this.position,
        locationProblem: clearLocationProblem ? null : locationProblem ?? this.locationProblem,
      );

  @override
  List<Object?> get props => [status, query, bags, failure, position, locationProblem];

  // Short on purpose: AppBlocObserver prints one line per change. No coordinates.
  @override
  String toString() =>
      '${status.name}(${bags == null ? '-' : '${bags!.length} túi'}, $query${failure == null ? '' : ', $failure'}'
      '${position == null ? '' : ', có vị trí'}${locationProblem == null ? '' : ', ${locationProblem!.name}'})';
}
