import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/navigation_data.dart';
import '../services/notification_service.dart';
import '../services/background_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';

class NotificationProvider with ChangeNotifier {
  final NotificationService _notificationService = NotificationService();
  final BackgroundService _backgroundService = BackgroundService();
  bool _isListening = false;
  NavigationData? _lastNotification;
  StreamSubscription<NavigationData>? _notificationSubscription;
  
  bool get isListening => _isListening;
  NavigationData? get lastNotification => _lastNotification;
  Stream<NavigationData> get notificationStream => _notificationService.notificationStream;
  
  NotificationProvider() {
    _loadListeningState();
    _setupNotificationListener();
  }
  
  Future<void> _loadListeningState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isListening = prefs.getBool(Constants.keyIsListening) ?? false;
      notifyListeners();
    } catch (e) {
      _isListening = false;
    }
  }
  
  void _setupNotificationListener() {
    _notificationSubscription = _notificationService.notificationStream.listen((data) {
      _lastNotification = data;
      notifyListeners();
    });
  }
  
  Future<bool> startListening() async {
    if (_isListening) return true;
    
    // Check notification access
    final hasAccess = await _notificationService.isNotificationAccessGranted();
    if (!hasAccess) {
      await _notificationService.openNotificationSettings();
      return false;
    }
    
    // Start foreground service
    final serviceStarted = await _backgroundService.startForegroundService();
    if (!serviceStarted) {
      return false;
    }
    
    _isListening = true;
    
    // Save state
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(Constants.keyIsListening, true);
    
    notifyListeners();
    return true;
  }
  
  Future<void> stopListening() async {
    if (!_isListening) return;
    
    await _backgroundService.stopForegroundService();
    _isListening = false;
    
    // Save state
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(Constants.keyIsListening, false);
    
    notifyListeners();
  }
  
  Future<bool> checkNotificationAccess() async {
    return await _notificationService.isNotificationAccessGranted();
  }
  
  Future<void> openNotificationSettings() async {
    await _notificationService.openNotificationSettings();
  }
  
  @override
  void dispose() {
    _notificationSubscription?.cancel();
    _notificationService.dispose();
    super.dispose();
  }
}

