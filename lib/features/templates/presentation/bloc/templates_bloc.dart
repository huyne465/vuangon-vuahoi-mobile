import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/bag_template.dart';
import '../../domain/usecases/template_usecases.dart';

class TemplatesRequested extends Equatable {
  const TemplatesRequested();

  @override
  List<Object?> get props => [];
}

class TemplatesState extends Equatable {
  const TemplatesState({this.status = Status.initial, this.items, this.failure});
  final Status status;
  final List<BagTemplate>? items;
  final Failure? failure;

  @override
  List<Object?> get props => [status, items, failure];

  @override
  String toString() =>
      '${status.name}(${items == null ? '-' : '${items!.length} túi mẫu'}${failure == null ? '' : ', $failure'})';
}

/// A store's bag templates, active first.
class TemplatesBloc extends Bloc<TemplatesRequested, TemplatesState> {
  TemplatesBloc({required this.getTemplates, required this.storeId}) : super(const TemplatesState()) {
    on<TemplatesRequested>(_onRequested, transformer: restartable());
  }

  final GetTemplatesUsecase getTemplates;
  final String storeId;

  Future<void> _onRequested(TemplatesRequested event, Emitter<TemplatesState> emit) async {
    emit(TemplatesState(status: Status.loading, items: state.items));
    final result = await getTemplates(storeId);
    emit(
      result.fold(
        (failure) => TemplatesState(status: Status.failure, items: state.items, failure: failure),
        (items) => TemplatesState(status: Status.success, items: items),
      ),
    );
  }
}
