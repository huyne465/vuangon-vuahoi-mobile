import 'package:flutter/foundation.dart';

/// The app's one log format, so HTTP, bloc and crash lines read the same:
///
///     12:03:41.120 I/HTTP  #7 GET /catalog/bags?category=bakery
///     12:03:41.304 D/Bloc  DiscoverBloc loading → success (12 túi)
///
/// Debug builds only: release prints nothing and sends nothing anywhere.
abstract final class AppLogger {
  /// Off in release builds. Tests flip it to check the silent path.
  static bool enabled = kDebugMode;

  static void d(String tag, String message) => _log('D', tag, message);
  static void i(String tag, String message) => _log('I', tag, message);
  static void w(String tag, String message, {Object? error, StackTrace? stack}) => _log('W', tag, message, error, stack);
  static void e(String tag, String message, {Object? error, StackTrace? stack}) => _log('E', tag, message, error, stack);

  static void _log(String level, String tag, String message, [Object? error, StackTrace? stack]) {
    if (!enabled) return;
    final t = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final time = '${two(t.hour)}:${two(t.minute)}:${two(t.second)}.${t.millisecond.toString().padLeft(3, '0')}';
    debugPrint('$time $level/${tag.padRight(5)} $message');
    if (error != null) debugPrint('  $error');
    if (stack != null) debugPrint(stack.toString());
  }
}
