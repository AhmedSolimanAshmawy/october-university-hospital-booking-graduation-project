import 'package:flutter/foundation.dart';

/// Hook for a crash-reporting service (Sentry / Firebase Crashlytics).
/// Set it once in main(): `AppLog.reporter = (e, s, {context}) => Sentry.captureException(e, stackTrace: s);`
typedef ErrorReporter = void Function(Object error, StackTrace? stack, {String? context});

/// Tiny logger. NEVER pass patient data (names, ids, bodies) to it.
class AppLog {
  AppLog._();
  static ErrorReporter? reporter;

  static void info(String message) {
    if (kDebugMode) debugPrint('[MAPSS] $message');
  }

  static void error(Object error, [StackTrace? stack, String? context]) {
    if (kDebugMode) {
      debugPrint('[MAPSS][error]${context != null ? ' $context' : ''}: $error');
    }
    reporter?.call(error, stack, context: context);
  }
}
