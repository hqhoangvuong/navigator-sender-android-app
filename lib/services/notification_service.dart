import 'dart:async';
import 'package:flutter/services.dart';
import '../models/navigation_data.dart';
import '../utils/constants.dart';

class NotificationService {
  // Use native channel for checkNotificationAccess and openNotificationSettings
  static const MethodChannel _nativeChannel = MethodChannel(Constants.nativeChannel);
  static const EventChannel _eventChannel = EventChannel('com.example.navigator_sender/notification_events');
  final StreamController<NavigationData> _notificationController = StreamController<NavigationData>.broadcast();
  StreamSubscription<dynamic>? _eventSubscription;
  
  Stream<NavigationData> get notificationStream => _notificationController.stream;
  
  NotificationService() {
    _setupNotificationListener();
  }
  
  void _setupNotificationListener() {
    _eventSubscription = _eventChannel.receiveBroadcastStream().listen(
      (event) {
        if (event is Map) {
          final data = event;
          final packageName = data['packageName'] as String?;
          
          // Only process Google Maps notifications
          if (packageName == Constants.googleMapsPackage) {
            try {
              final notificationData = Map<String, dynamic>.from(data.map(
                (key, value) => MapEntry(key.toString(), value)
              ));
              
              final navigationData = NavigationData.fromNotification(notificationData);
              _notificationController.add(navigationData);
            } catch (e) {
              // Handle parsing error
              print('Error parsing notification: $e');
            }
          }
        }
      },
      onError: (error) {
        print('Error receiving notification event: $error');
      },
    );
  }
  
  // Check if notification access is granted
  Future<bool> isNotificationAccessGranted() async {
    try {
      final result = await _nativeChannel.invokeMethod<bool>('checkNotificationAccess');
      return result ?? false;
    } catch (e) {
      print('Error checking notification access: $e');
      return false;
    }
  }
  
  // Open notification settings
  Future<void> openNotificationSettings() async {
    try {
      await _nativeChannel.invokeMethod('openNotificationSettings');
    } catch (e) {
      print('Error opening notification settings: $e');
    }
  }
  
  void dispose() {
    _eventSubscription?.cancel();
    _notificationController.close();
  }
}

