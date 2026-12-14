/// The levels the core distinguishes in its log lines.
enum CoreLogLevel {
  debug,
  info,
  warning,
  error,
}

/// A sink for the core's log lines: the app pipes them into its own
/// logging, the command line prints them to stderr, and nobody has to.
typedef CoreLogHandler = void Function(
  CoreLogLevel level,
  String message,
  Object? error,
);

/// Structured logging of the day logic, kept free of any UI dependency:
/// the core only ever calls [handler], and stays silent when none is set.
class CoreLog {
  /// Where the core writes its log lines.
  static CoreLogHandler? handler;

  /// Log a debug message.
  static void d(String message, {Object? error}) =>
      handler?.call(CoreLogLevel.debug, message, error);

  /// Log an info message.
  static void i(String message, {Object? error}) =>
      handler?.call(CoreLogLevel.info, message, error);

  /// Log a warning.
  static void w(String message, {Object? error}) =>
      handler?.call(CoreLogLevel.warning, message, error);

  /// Log an error.
  static void e(String message, {Object? error}) =>
      handler?.call(CoreLogLevel.error, message, error);
}
