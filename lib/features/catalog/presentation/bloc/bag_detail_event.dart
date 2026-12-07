import 'package:equatable/equatable.dart';

sealed class BagDetailEvent extends Equatable {
  const BagDetailEvent();

  @override
  List<Object?> get props => [];
}

/// Opening the screen and "Thử lại": fetch the latest stock and availability.
class BagDetailRequested extends BagDetailEvent {
  const BagDetailRequested();

  @override
  String toString() => 'BagDetailRequested';
}
