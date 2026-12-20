import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Shared date/duration formatting and lightweight Flutter interaction helpers.
class Helpers {
  const Helpers._();

  /// Formats [startDate] relative to now (e.g., `Just now`, `5m ago`, `2d ago`).
  static String getTimeDifference(DateTime startDate) {
    final difference = DateTime.now().difference(startDate);
    if (difference.isNegative || difference.inSeconds < 1) {
      return 'Just now';
    }
    if (difference.inDays > 0) {
      final days = difference.inDays;
      return days == 1 ? '1 day ago' : '$days days ago';
    }
    if (difference.inHours > 0) {
      final hours = difference.inHours;
      return hours == 1 ? '1 hr ago' : '$hours hrs ago';
    }
    if (difference.inMinutes > 0) {
      final minutes = difference.inMinutes;
      return minutes == 1 ? '1 min ago' : '$minutes mins ago';
    }
    final seconds = difference.inSeconds;
    return seconds == 1 ? '1 sec ago' : '$seconds secs ago';
  }

  static String formatDuration(Duration d) {
    final days = d.inDays;
    final hours = d.inHours % 24;
    final minutes = d.inMinutes % 60;
    final seconds = d.inSeconds % 60;
    return '${days}d ${hours}h ${minutes}m ${seconds}s';
  }

  static String formatDate(DateTime dateTime) {
    return DateFormat('MMM dd, yyyy').format(dateTime);
  }

  static String formatTime(DateTime dateTime) {
    return DateFormat('HH:mm').format(dateTime);
  }

  /// Unfocuses the currently active input without allocating a new [FocusNode].
  static void dismissKeyboard([BuildContext? context]) {
    FocusManager.instance.primaryFocus?.unfocus();
  }

  /// Copies [text] to the system clipboard.
  static Future<void> copyToClipboard({required String text}) {
    return Clipboard.setData(ClipboardData(text: text));
  }
}
