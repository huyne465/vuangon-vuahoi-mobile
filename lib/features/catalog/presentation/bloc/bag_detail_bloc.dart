import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../domain/entities/bag.dart';
import '../../domain/usecases/get_bag_usecase.dart';
import 'bag_detail_event.dart';
import 'bag_detail_state.dart';

class BagDetailBloc extends Bloc<BagDetailEvent, BagDetailState> {
  /// [initial] is the list's copy, shown while the fresh one loads.
  BagDetailBloc({required this.getBag, required this.id, Bag? initial}) : super(BagDetailState(bag: initial)) {
    on<BagDetailRequested>(_onRequested, transformer: droppable()); // ignore taps while a fetch is running
  }

  final GetBagUsecase getBag;
  final String id;

  Future<void> _onRequested(BagDetailRequested event, Emitter<BagDetailState> emit) async {
    emit(BagDetailState(status: Status.loading, bag: state.bag));
    final result = await getBag(id);
    emit(result.fold(
      (failure) => BagDetailState(status: Status.failure, bag: state.bag, failure: failure),
      (bag) => BagDetailState(status: Status.success, bag: bag),
    ));
  }
}
