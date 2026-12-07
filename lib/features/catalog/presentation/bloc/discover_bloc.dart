import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stream_transform/stream_transform.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../domain/entities/bag_query.dart';
import '../../domain/usecases/get_bags_usecase.dart';
import 'discover_event.dart';
import 'discover_state.dart';

const searchDebounce = Duration(milliseconds: 350);

class DiscoverBloc extends Bloc<DiscoverEvent, DiscoverState> {
  DiscoverBloc({required this.getBags}) : super(const DiscoverState()) {
    on<DiscoverEvent>(_onEvent, transformer: _latestWins);
  }

  final GetBagsUsecase getBags;

  /// Search keystrokes wait for a [searchDebounce] pause; other events go straight
  /// through. Any new event cancels the request in flight, so a late answer to an
  /// old query never replaces the newer one.
  static Stream<DiscoverEvent> _latestWins(Stream<DiscoverEvent> events, EventMapper<DiscoverEvent> mapper) {
    final typing = events.where((e) => e is DiscoverSearchChanged).debounce(searchDebounce);
    final rest = events.where((e) => e is! DiscoverSearchChanged);
    return restartable<DiscoverEvent>()(rest.merge(typing), mapper);
  }

  Future<void> _onEvent(DiscoverEvent event, Emitter<DiscoverState> emit) async {
    final current = state.query;
    final query = switch (event) {
      DiscoverRequested() => current,
      DiscoverFiltersChanged(:final category, :final sort) => BagQuery(category: category, sort: sort, q: current.q),
      DiscoverSearchChanged(:final text) => BagQuery(category: current.category, sort: current.sort, q: text.trim()),
    };
    // "banh" → "banh " changes nothing on screen: skip the request.
    if (event is DiscoverSearchChanged && query == current && state.status == Status.success) return;

    emit(DiscoverState(status: Status.loading, query: query, bags: state.bags));
    final result = await getBags(query);
    emit(result.fold(
      (failure) => DiscoverState(status: Status.failure, query: query, bags: state.bags, failure: failure),
      (bags) => DiscoverState(status: Status.success, query: query, bags: bags),
    ));
  }
}
