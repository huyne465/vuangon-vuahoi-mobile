import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/core/logging/app_bloc_observer.dart';
import 'package:vuangon_vuahoi/core/logging/app_logger.dart';

List<String> captureLogs() {
  final lines = <String>[];
  debugPrint = (String? message, {int? wrapWidth}) => lines.add(message ?? '');
  addTearDown(() => debugPrint = debugPrintThrottled);
  return lines;
}

class _CounterCubit extends Cubit<int> {
  _CounterCubit() : super(0);
  void increment() => emit(state + 1);
  void crash() => addError(StateError('boom'), StackTrace.current);
}

void main() {
  test('prints time, level and tag on one line', () {
    final logs = captureLogs();

    AppLogger.i('HTTP', 'hello');

    expect(logs.single, matches(RegExp(r'^\d\d:\d\d:\d\d\.\d{3} I/HTTP +hello$')));
  });

  test('prints nothing when disabled (release builds)', () {
    final logs = captureLogs();
    AppLogger.enabled = false;
    addTearDown(() => AppLogger.enabled = true);

    AppLogger.e('App', 'crash', error: StateError('x'));

    expect(logs, isEmpty);
  });

  test('bloc observer logs state changes and errors with the bloc name', () async {
    final logs = captureLogs();
    final previous = Bloc.observer;
    Bloc.observer = AppBlocObserver();
    addTearDown(() => Bloc.observer = previous);
    final cubit = _CounterCubit();

    cubit.increment();
    cubit.crash();
    await cubit.close();

    expect(logs, contains(matches(RegExp(r'D/Bloc +_CounterCubit 0 → 1$'))));
    expect(logs, contains(matches(RegExp(r'E/Bloc +_CounterCubit Bad state: boom'))));
  });

  test('bloc observer names events but never prints what the user typed', () async {
    final logs = captureLogs();
    final previous = Bloc.observer;
    Bloc.observer = AppBlocObserver();
    addTearDown(() => Bloc.observer = previous);
    final bloc = _CodeBloc();

    bloc.add(const _CodeSubmitted('65360326'));
    await bloc.close();

    expect(logs, contains(matches(RegExp(r'D/Bloc +_CodeBloc ← _CodeSubmitted$'))));
    expect(logs.where((l) => l.contains('65360326')), isEmpty);
  });
}

class _CodeSubmitted {
  const _CodeSubmitted(this.code);
  final String code;

  @override
  String toString() => '_CodeSubmitted($code)';
}

class _CodeBloc extends Bloc<_CodeSubmitted, int> {
  _CodeBloc() : super(0) {
    on<_CodeSubmitted>((_, _) {});
  }
}
