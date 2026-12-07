import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/revenue.dart';
import '../../domain/usecases/get_revenue_usecase.dart';

sealed class RevenueEvent extends Equatable {
  const RevenueEvent();

  @override
  List<Object?> get props => [];
}

/// Loads (or reloads) the month on screen.
class RevenueRequested extends RevenueEvent {
  const RevenueRequested();
}

/// Moves to the previous (-1) or next (+1) month; never past the current one.
class RevenueMonthMoved extends RevenueEvent {
  const RevenueMonthMoved(this.by);
  final int by;

  @override
  List<Object?> get props => [by];
}

/// A calendar month in Vietnam.
typedef Month = ({int year, int month});

Month vnMonthOf(DateTime instant) {
  final vn = instant.toUtc().add(const Duration(hours: 7));
  return (year: vn.year, month: vn.month);
}

String _two(int n) => n.toString().padLeft(2, '0');

/// The month's first day and its last (today's date while it is the current month), as YYYY-MM-DD.
(String, String) monthRange(Month m, DateTime now) {
  final vnNow = now.toUtc().add(const Duration(hours: 7));
  final last = DateTime.utc(m.year, m.month + 1, 0).day;
  final isCurrent = vnNow.year == m.year && vnNow.month == m.month;
  return ('${m.year}-${_two(m.month)}-01', '${m.year}-${_two(m.month)}-${_two(isCurrent ? vnNow.day : last)}');
}

class RevenueState extends Equatable {
  const RevenueState({required this.month, this.status = Status.initial, this.revenue, this.failure});
  final Month month;
  final Status status;
  final Revenue? revenue;
  final Failure? failure;

  bool get lostAccess => switch (failure) { ServerFailure(code: 'FORBIDDEN') => true, _ => false };

  @override
  List<Object?> get props => [month, status, revenue, failure];

  @override
  String toString() => '${status.name}(${month.month}/${month.year}${failure == null ? '' : ', $failure'})';
}

/// "Doanh thu": one month of the store's sales and its online balance.
class RevenueBloc extends Bloc<RevenueEvent, RevenueState> {
  RevenueBloc({required this.getRevenue, required this.storeId, DateTime Function()? clock})
      : _now = clock ?? DateTime.now,
        super(RevenueState(month: vnMonthOf((clock ?? DateTime.now)()))) {
    on<RevenueEvent>(_onEvent, transformer: restartable()); // a newer month cancels the older load
  }

  final GetRevenueUsecase getRevenue;
  final String storeId;
  final DateTime Function() _now;

  Future<void> _onEvent(RevenueEvent event, Emitter<RevenueState> emit) async {
    var month = state.month;
    if (event is RevenueMonthMoved) {
      final moved = DateTime.utc(month.year, month.month + event.by);
      final current = vnMonthOf(_now());
      if (moved.isAfter(DateTime.utc(current.year, current.month))) return;
      month = (year: moved.year, month: moved.month);
    }
    // Keep the figures on screen only while reloading the same month.
    final shown = month == state.month ? state.revenue : null;
    emit(RevenueState(month: month, status: Status.loading, revenue: shown));
    final (from, to) = monthRange(month, _now());
    final result = await getRevenue((storeId: storeId, from: from, to: to));
    emit(result.fold(
      (failure) => RevenueState(month: month, status: Status.failure, revenue: shown, failure: failure),
      (revenue) => RevenueState(month: month, status: Status.success, revenue: revenue),
    ));
  }
}
