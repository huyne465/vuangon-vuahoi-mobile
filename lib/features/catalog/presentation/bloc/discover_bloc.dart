import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stream_transform/stream_transform.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/location/device_location.dart';
import '../../../../core/location/geo.dart';
import '../../domain/entities/bag.dart';
import '../../domain/entities/bag_query.dart';
import '../../domain/usecases/get_bags_usecase.dart';
import 'discover_event.dart';
import 'discover_state.dart';

const searchDebounce = Duration(milliseconds: 350);

class DiscoverBloc extends Bloc<DiscoverEvent, DiscoverState> {
  DiscoverBloc({required this.getBags, required this.location}) : super(const DiscoverState()) {
    on<DiscoverEvent>(_onEvent, transformer: _latestWins);
    on<DiscoverLocationRequested>(_onLocate, transformer: droppable());
  }

  final GetBagsUsecase getBags;
  final DeviceLocation location;

  /// Search keystrokes wait for a [searchDebounce] pause; other events go straight
  /// through. Any new event cancels the request in flight, so a late answer to an
  /// old query never replaces the newer one.
  static Stream<DiscoverEvent> _latestWins(Stream<DiscoverEvent> events, EventMapper<DiscoverEvent> mapper) {
    final typing = events.where((e) => e is DiscoverSearchChanged).debounce(searchDebounce);
    final rest = events.where((e) => e is! DiscoverSearchChanged && e is! DiscoverLocationRequested);
    return restartable<DiscoverEvent>()(rest.merge(typing), mapper);
  }

  Future<void> _onEvent(DiscoverEvent event, Emitter<DiscoverState> emit) async {
    final current = state.query;
    final query = switch (event) {
      DiscoverRequested() => current,
      DiscoverFiltersChanged(:final category, :final sort) => BagQuery(category: category, sort: sort, q: current.q),
      DiscoverSearchChanged(:final text) => BagQuery(category: current.category, sort: current.sort, q: text.trim()),
      DiscoverLocationRequested() => current, // never reaches here: _onLocate handles it, outside the restartable queue
    };
    // "banh" -> "banh " changes nothing on screen: skip the request.
    if (event is DiscoverSearchChanged && query == current && state.status == Status.success) return;

    // "Gần tôi" needs the phone's position; ask while the bags load.
    final located = query.sort == BagSort.nearest && state.position == null ? location.current() : null;
    emit(DiscoverState(
      status: Status.loading,
      query: query,
      bags: state.bags,
      position: state.position,
      locationProblem: state.locationProblem,
    ));
    final result = await getBags(query);
    var position = state.position;
    var problem = state.locationProblem;
    if (located != null) {
      (await located).fold((p) => problem = p, (here) {
        position = here;
        problem = null;
      });
    }
    emit(result.fold(
      (failure) => DiscoverState(
        status: Status.failure,
        query: query,
        bags: state.bags,
        failure: failure,
        position: position,
        locationProblem: problem,
      ),
      (bags) => DiscoverState(
        status: Status.success,
        query: query,
        bags: query.sort == BagSort.nearest ? sortNearest(bags, position) : bags,
        position: position,
        locationProblem: problem,
      ),
    ));
  }

  Future<void> _onLocate(DiscoverLocationRequested event, Emitter<DiscoverState> emit) async {
    if (state.position != null) return;
    final result = await location.current();
    emit(result.fold(
      (problem) => state.copyWith(locationProblem: problem),
      (here) {
        final bags = state.bags;
        return state.copyWith(
          position: here,
          clearLocationProblem: true,
          bags: bags != null && state.query.sort == BagSort.nearest ? sortNearest(bags, here) : null,
        );
      },
    ));
  }
}

/// Closest store first; bags whose store has no coordinates (or no position known) keep their order, last.
List<Bag> sortNearest(List<Bag> bags, GeoPoint? from) {
  if (from == null) return bags;
  final keyed = [
    for (final (i, bag) in bags.indexed) (i, bag, bag.store.point == null ? null : distanceMeters(from, bag.store.point!)),
  ]..sort((a, b) {
      if (a.$3 == null || b.$3 == null) return a.$3 == b.$3 ? a.$1 - b.$1 : (a.$3 == null ? 1 : -1);
      final byDistance = a.$3!.compareTo(b.$3!);
      return byDistance != 0 ? byDistance : a.$1 - b.$1;
    });
  return [for (final k in keyed) k.$2];
}
