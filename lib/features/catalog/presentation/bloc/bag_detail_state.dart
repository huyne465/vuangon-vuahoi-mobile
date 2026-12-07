import 'package:equatable/equatable.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/bag.dart';

class BagDetailState extends Equatable {
  const BagDetailState({this.status = Status.initial, this.bag, this.failure});

  final Status status;

  /// What is on screen: the list's copy first, then the fresh one.
  final Bag? bag;
  final Failure? failure;

  /// The API no longer has this bag (store paused, listing removed): nothing left to show.
  bool get isGone => switch (failure) { ServerFailure(code: 'NOT_FOUND') => true, _ => false };

  @override
  List<Object?> get props => [status, bag, failure];

  @override
  String toString() => '${status.name}(${bag == null ? '-' : '${bag!.id} còn ${bag!.quantityLeft}'}${failure == null ? '' : ', $failure'})';
}
