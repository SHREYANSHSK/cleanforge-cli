import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

/// Centralized logger guarded to suppress verbose output in release builds.
class Log {
  const Log._();

  static final Logger _logger = Logger(
    level: kDebugMode ? Level.trace : Level.off,
    filter: DevelopmentFilter(),
    printer: PrettyPrinter(
      methodCount: 3,
      lineLength: 120,
    ),
  );

  static void verbose(
    dynamic message, [
    dynamic error,
    StackTrace? stackTrace,
  ]) {
    if (!kDebugMode) return;
    _logger.t(message, error: error, stackTrace: stackTrace);
  }

  static void debug(
    dynamic message, [
    dynamic error,
    StackTrace? stackTrace,
  ]) {
    if (!kDebugMode) return;
    _logger.d(message, error: error, stackTrace: stackTrace);
  }

  static void info(
    dynamic message, [
    dynamic error,
    StackTrace? stackTrace,
  ]) {
    if (!kDebugMode) return;
    _logger.i(message, error: error, stackTrace: stackTrace);
  }

  static void warning(
    dynamic message, [
    dynamic error,
    StackTrace? stackTrace,
  ]) {
    if (!kDebugMode) return;
    _logger.w(message, error: error, stackTrace: stackTrace);
  }

  static void error(
    dynamic message, [
    dynamic error,
    StackTrace? stackTrace,
  ]) {
    if (!kDebugMode) return;
    _logger.e(message, error: error, stackTrace: stackTrace);
  }

  static void highlight(
    dynamic message, [
    dynamic error,
    StackTrace? stackTrace,
  ]) {
    if (!kDebugMode) return;
    _logger.f(message, error: error, stackTrace: stackTrace);
  }
}
