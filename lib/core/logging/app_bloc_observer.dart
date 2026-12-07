import 'package:flutter_bloc/flutter_bloc.dart';

import 'app_logger.dart';

/// Logs every bloc/cubit: events in, state changes out, errors with stack.
/// States should keep `toString()` short (status + counts, no personal data) so each change stays one line.
class AppBlocObserver extends BlocObserver {
  @override
  void onEvent(Bloc<dynamic, dynamic> bloc, Object? event) {
    super.onEvent(bloc, event);
    // The event's type only: events carry what the user typed (email, sign-in code, phone number).
    AppLogger.d('Bloc', '${bloc.runtimeType} ← ${event.runtimeType}');
  }

  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    super.onChange(bloc, change);
    AppLogger.d('Bloc', '${bloc.runtimeType} ${change.currentState} → ${change.nextState}');
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    AppLogger.e('Bloc', '${bloc.runtimeType} $error', stack: stackTrace);
    super.onError(bloc, error, stackTrace);
  }
}
