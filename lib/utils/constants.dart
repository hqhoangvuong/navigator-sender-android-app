class Constants {
  // Method channel names
  static const String nativeChannel = 'com.example.navigator_sender/native';
  static const String notificationChannel = 'com.example.navigator_sender/notification';
  
  // SharedPreferences keys
  static const String keyBleServiceUuid = 'ble_service_uuid';
  static const String keyBleCharacteristicUuid = 'ble_characteristic_uuid';
  static const String keyBleCharacteristicNavUuid = 'ble_characteristic_nav_uuid';
  static const String keyBleCharacteristicNavGraphicUuid = 'ble_characteristic_nav_graphic_uuid';
  static const String keyScreenBrightness = 'screen_brightness';
  static const String keyLastConnectedDevice = 'last_connected_device';
  static const String keyIsListening = 'is_listening';
  
  // Google Maps package name
  static const String googleMapsPackage = 'com.google.android.apps.maps';
  
  // BLE defaults
  static const String defaultServiceUuid = '0000ffe0-0000-1000-8000-00805f9b34fb';
  // Renamed default characteristic identifier used by the app when not configured in UI
  static const String targetDefaultCharacteristicUuid = '0000ffe1-0000-1000-8000-00805f9b34fb';
  // New default UUIDs for navigation payloads (generated here as app defaults)
  static const String targetNavCharacteristicUuid = '0000ffea-0000-1000-8000-00805f9b34fb';
  static const String targetNavGraphicCharacteristicUuid = '0000ffeb-0000-1000-8000-00805f9b34fb';
  
  // Notification IDs
  static const int foregroundServiceNotificationId = 1;
}

