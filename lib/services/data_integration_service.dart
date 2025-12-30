import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/navigation_data.dart';
import '../providers/ble_provider.dart';
import '../providers/notification_provider.dart';
import '../utils/data_queue.dart';

class DataIntegrationService {
  final BleProvider _bleProvider;
  final NotificationProvider _notificationProvider;
  final DataQueue _dataQueue = DataQueue();
  StreamSubscription<NavigationData>? _notificationSubscription;
  Timer? _queueProcessor;
  bool _isProcessing = false;
  NavigationData? _lastSentData;
  DateTime? _lastSendTime;
  
  DataIntegrationService({
    required BleProvider bleProvider,
    required NotificationProvider notificationProvider,
  })  : _bleProvider = bleProvider,
        _notificationProvider = notificationProvider {
    _setupNotificationListener();
    _startQueueProcessor();
  }
  
  void _setupNotificationListener() {
    _notificationSubscription = _notificationProvider.notificationStream.listen(
      (navigationData) {
        _handleNavigationData(navigationData);
      },
    );
  }
  
  Future<void> _handleNavigationData(NavigationData data) async {
    // Skip if this is the same data we just sent (deduplication)
    if (_isDuplicateData(data)) {
      debugPrint('Skipping duplicate navigation data (timestamp: ${data.timestamp})');
      return;
    }
    
    // Try to send immediately if connected
    if (_bleProvider.isConnected) {
      final success = await _sendData(data);
      // Only add to queue if send failed
      if (!success) {
        // Clear old queue data and only keep this latest one
        _dataQueue.clear();
        _dataQueue.add(data);
        debugPrint('Failed to send navigation data, queued for retry');
        // Trigger queue processing after a short delay
        Future.delayed(const Duration(milliseconds: 500), () => _triggerQueueProcessing());
      }
    } else {
      // Not connected, clear old data and only keep the latest
      _dataQueue.clear();
      _dataQueue.add(data);
    }
  }
  
  bool _isDuplicateData(NavigationData data) {
    // Check if this is the same data we just sent (within last 5 seconds)
    if (_lastSentData == null || _lastSendTime == null) {
      return false;
    }
    
    final timeSinceLastSend = DateTime.now().difference(_lastSendTime!);
    if (timeSinceLastSend.inSeconds > 5) {
      return false; // Too much time has passed, not a duplicate
    }
    
    // Check if content is the same (ignore timestamp for comparison)
    // This catches cases where Google Maps sends the same notification with slightly different timestamps
    return _lastSentData!.title == data.title &&
           _lastSentData!.text == data.text &&
           _lastSentData!.bigText == data.bigText &&
           _lastSentData!.subText == data.subText;
  }
  
  Future<bool> _sendData(NavigationData data) async {
    try {
      final success = await _bleProvider.sendNavigationData(data);
      if (success) {
        // Track last sent data to prevent duplicates
        _lastSentData = data;
        _lastSendTime = DateTime.now();
      }
      return success;
    } catch (e) {
      debugPrint('Error sending navigation data: $e');
      return false;
    }
  }
  
  void _startQueueProcessor() {
    // Process queue periodically, but only if there's data and we're connected
    // This is a fallback - primary processing happens when data is added or device connects
    _queueProcessor = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (!_isProcessing && _dataQueue.isNotEmpty && _bleProvider.isConnected) {
        _processQueue();
      }
    });
  }
  
  // Process queue immediately when needed
  void _triggerQueueProcessing() {
    if (!_isProcessing && _dataQueue.isNotEmpty && _bleProvider.isConnected) {
      _processQueue();
    }
  }
  
  Future<void> _processQueue() async {
    if (_isProcessing || !_bleProvider.isConnected) return;
    
    _isProcessing = true;
    
    try {
      // Process queue but skip duplicates and old data
      while (_dataQueue.isNotEmpty && _bleProvider.isConnected) {
        final data = _dataQueue.remove();
        if (data != null) {
          // Skip if it's a duplicate of what we just sent
          if (_isDuplicateData(data)) {
            debugPrint('Skipping duplicate data in queue (timestamp: ${data.timestamp})');
            continue;
          }
          
          // Check if this data is too old (more than 10 seconds)
          final dataTime = DateTime.fromMillisecondsSinceEpoch(data.timestamp);
          final age = DateTime.now().difference(dataTime);
          if (age.inSeconds > 10) {
            debugPrint('Skipping old queued data (age: ${age.inSeconds}s)');
            continue;
          }
          
          // Send the data
          await _sendData(data);
          // Small delay between sends
          await Future.delayed(const Duration(milliseconds: 100));
        }
      }
    } finally {
      _isProcessing = false;
    }
  }
  
  // Manually process queue (e.g., when device connects)
  Future<void> processQueue() async {
    await _processQueue();
  }
  
  void dispose() {
    _notificationSubscription?.cancel();
    _queueProcessor?.cancel();
    _dataQueue.clear();
  }
}

