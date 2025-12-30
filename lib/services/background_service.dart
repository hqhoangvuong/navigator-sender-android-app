import 'dart:async';
import 'package:flutter/services.dart';
import '../utils/constants.dart';

class BackgroundService {
  static const MethodChannel _channel = MethodChannel(Constants.nativeChannel);
  
  // Start foreground service
  Future<bool> startForegroundService() async {
    try {
      final result = await _channel.invokeMethod<bool>('startForegroundService');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }
  
  // Stop foreground service
  Future<bool> stopForegroundService() async {
    try {
      final result = await _channel.invokeMethod<bool>('stopForegroundService');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }
  
  // Update notification text
  Future<bool> updateNotification(String text) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'updateNotification',
        {'text': text},
      );
      return result ?? false;
    } catch (e) {
      return false;
    }
  }
}

