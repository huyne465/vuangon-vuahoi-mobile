import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/error/failures.dart';
import '../../../templates/domain/entities/bag_template.dart';
import '../../../templates/domain/usecases/template_usecases.dart';
import '../../domain/entities/listing.dart';
import '../../domain/usecases/schedule_usecases.dart';

/// How far ahead a store may schedule (the API's limit).
const maxDaysAhead = 30;

/// The Vietnam calendar date of [instant] moved by [days], as YYYY-MM-DD.
String vnDateOf(DateTime instant, [int days = 0]) {
  final vn = instant.toUtc().add(Duration(hours: 7, days: days));
  return '${vn.year}-${vn.month.toString().padLeft(2, '0')}-${vn.day.toString().padLeft(2, '0')}';
}

sealed class ScheduleEvent extends Equatable {
  const ScheduleEvent();

  @override
  List<Object?> get props => [];
}

/// Show the day [offset] days from today (0 = today).
class ScheduleDayChosen extends ScheduleEvent {
  const ScheduleDayChosen(this.offset);
  final int offset;

  @override
  List<Object?> get props => [offset];
}

class ScheduleRefreshed extends ScheduleEvent {
  const ScheduleRefreshed();
}

sealed class ScheduleAction extends ScheduleEvent {
  const ScheduleAction();
}

/// Add [draft] to the day, or change [existing] to match it.
class ListingSaved extends ScheduleAction {
  const ListingSaved(this.draft, {this.existing});
  final ListingDraft draft;
  final Listing? existing;

  @override
  List<Object?> get props => [draft, existing];
}

class ListingPauseToggled extends ScheduleAction {
  const ListingPauseToggled(this.listing);
  final Listing listing;

  @override
  List<Object?> get props => [listing];
}

class ScheduleCopied extends ScheduleAction {
  const ScheduleCopied();
}

enum ScheduleActionKind { save, pause, copy }

class ScheduleState extends Equatable {
  const ScheduleState({
    required this.offset,
    required this.date,
    this.items,
    this.templates = const [],
    this.status = Status.initial,
    this.action,
    this.failure,
    this.copied,
  });

  /// Days from today, 0..[maxDaysAhead].
  final int offset;
  final String date;

  /// Null until the day has loaded once.
  final List<Listing>? items;

  /// The store's bags still sold, for adding to the day.
  final List<BagTemplate> templates;

  /// Of the last request: loading the day ([action] null) or an owner's change.
  final Status status;
  final ScheduleActionKind? action;
  final Failure? failure;
  final int? copied;

  bool get busy => status == Status.loading && action != null;

  @override
  List<Object?> get props => [offset, date, items, templates, status, action, failure, copied];

  @override
  String toString() =>
      '${status.name}(${action?.name ?? 'day'} $date, ${items == null ? '-' : '${items!.length} túi'}${failure == null ? '' : ', $failure'})';
}

/// One store's schedule, a day at a time: loads restart when the day changes; owners' changes run one at a time.
class ScheduleBloc extends Bloc<ScheduleEvent, ScheduleState> {
  ScheduleBloc({
    required this.getSchedule,
    required this.getTemplates,
    required this.save,
    required this.setPaused,
    required this.copy,
    required this.storeId,
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now,
       super(ScheduleState(offset: 0, date: vnDateOf((clock ?? DateTime.now)()))) {
    on<ScheduleDayChosen>(
      (e, emit) => _load(e.offset.clamp(0, maxDaysAhead), emit, withTemplates: state.items == null),
      transformer: restartable(),
    );
    on<ScheduleRefreshed>((_, emit) => _load(state.offset, emit, withTemplates: true), transformer: restartable());
    on<ScheduleAction>(_onAction, transformer: droppable());
  }

  final GetScheduleUsecase getSchedule;
  final GetTemplatesUsecase getTemplates;
  final SaveListingUsecase save;
  final SetListingPausedUsecase setPaused;
  final CopyPreviousDayUsecase copy;
  final String storeId;
  final DateTime Function() _now;

  /// The day, and with it the bags still sold (they change in "Túi mẫu"), which only the add sheet needs.
  Future<void> _load(int offset, Emitter<ScheduleState> emit, {required bool withTemplates}) async {
    final date = vnDateOf(_now(), offset);
    emit(
      ScheduleState(
        offset: offset,
        date: date,
        items: date == state.date ? state.items : null,
        templates: state.templates,
        status: Status.loading,
      ),
    );
    final (result, all) = await (
      getSchedule((storeId: storeId, date: date)),
      withTemplates ? getTemplates(storeId) : Future<Either<Failure, List<BagTemplate>>?>.value(),
    ).wait;
    final templates =
        all?.fold(
          (_) => null,
          (all) => [
            for (final t in all)
              if (!t.archived) t,
          ],
        ) ??
        state.templates;
    emit(
      result.fold(
        (failure) => ScheduleState(
          offset: offset,
          date: date,
          items: state.items,
          templates: templates,
          status: Status.failure,
          failure: failure,
        ),
        (day) =>
            ScheduleState(offset: offset, date: date, items: day.items, templates: templates, status: Status.success),
      ),
    );
  }

  Future<void> _onAction(ScheduleAction event, Emitter<ScheduleState> emit) async {
    final kind = switch (event) {
      ListingSaved() => ScheduleActionKind.save,
      ListingPauseToggled() => ScheduleActionKind.pause,
      ScheduleCopied() => ScheduleActionKind.copy,
    };
    final date = state.date;
    emit(_copyWith(status: Status.loading, action: kind));
    switch (event) {
      case ListingSaved(:final draft, :final existing):
        _settle(emit, kind, date, await save((storeId: storeId, date: date, existing: existing, draft: draft)));
      case ListingPauseToggled(:final listing):
        _settle(
          emit,
          kind,
          date,
          await setPaused((storeId: storeId, listingId: listing.id, paused: listing.status != ListingStatus.paused)),
        );
      case ScheduleCopied():
        final result = await copy((storeId: storeId, to: date));
        result.fold(
          (failure) => emit(_copyWith(status: Status.failure, action: kind, failure: failure)),
          (day) => emit(
            day.date == state.date
                ? _copyWith(items: day.items, status: Status.success, action: kind, copied: day.copied ?? 0)
                : _copyWith(status: Status.success, action: kind, copied: day.copied ?? 0),
          ),
        );
    }
  }

  /// Puts the saved listing in place (or in time order, if new) when its day is still the one shown.
  void _settle(Emitter<ScheduleState> emit, ScheduleActionKind kind, String date, Either<Failure, Listing> result) {
    result.fold((failure) => emit(_copyWith(status: Status.failure, action: kind, failure: failure)), (saved) {
      final items = [...?state.items];
      if (date == state.date) {
        final i = items.indexWhere((l) => l.id == saved.id);
        if (i >= 0) {
          items[i] = saved;
        } else {
          items
            ..add(saved)
            ..sort((a, b) {
              final byTime = a.pickupStart.compareTo(b.pickupStart);
              return byTime != 0 ? byTime : a.name.compareTo(b.name);
            });
        }
      }
      emit(_copyWith(items: items, status: Status.success, action: kind));
    });
  }

  ScheduleState _copyWith({
    List<Listing>? items,
    required Status status,
    ScheduleActionKind? action,
    Failure? failure,
    int? copied,
  }) => ScheduleState(
    offset: state.offset,
    date: state.date,
    items: items ?? state.items,
    templates: state.templates,
    status: status,
    action: action,
    failure: failure,
    copied: copied,
  );
}
