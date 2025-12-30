import 'package:flutter/foundation.dart';

class Logger {
  static const String _tag = 'NavigationSender';
  
  static void d(String message, [Object? error, StackTrace? stackTrace]) {
    if (kDebugMode) {
      debugPrint('[$_tag] DEBUG: $message');
      if (error != null) {
        debugPrint('[$_tag] ERROR: $error');
        if (stackTrace != null) {
          debugPrint('[$_tag] STACK: $stackTrace');
        }
      }
    }
  }
  
  static void i(String message) {
    if (kDebugMode) {
      debugPrint('[$_tag] INFO: $message');
    }
  }
  
  static void w(String message) {
    if (kDebugMode) {
      debugPrint('[$_tag] WARN: $message');
    }
  }
  
  static void e(String message, [Object? error, StackTrace? stackTrace]) {
    debugPrint('[$_tag] ERROR: $message');
    if (error != null) {
      debugPrint('[$_tag] ERROR DETAIL: $error');
      if (stackTrace != null) {
        debugPrint('[$_tag] STACK: $stackTrace');
      }
    }
  }
}

