import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/services.dart';

class PermissionService {
  static const MethodChannel _channel = MethodChannel('com.example.navigator_sender/native');
  
  // Check if all required permissions are granted
  Future<Map<Permission, PermissionStatus>> checkAllPermissions() async {
    final permissions = getRequiredPermissions();
    final statuses = await permissions.request();
    return statuses;
  }
  
  // Get list of required permissions
  List<Permission> getRequiredPermissions() {
    return [
      Permission.bluetooth,
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location,
      Permission.locationWhenInUse,
      Permission.notification,
    ];
  }
  
  // Check individual permission status
  Future<bool> isPermissionGranted(Permission permission) async {
    final status = await permission.status;
    return status.isGranted;
  }
  
  // Request a specific permission
  Future<bool> requestPermission(Permission permission) async {
    final status = await permission.request();
    return status.isGranted;
  }
  
  // Check if notification access is granted (requires system settings)
  Future<bool> isNotificationAccessGranted() async {
    try {
      // This requires checking via native code or using a plugin
      // For now, we'll use a workaround by checking if we can access notification listener
      final result = await _channel.invokeMethod<bool>('checkNotificationAccess');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }
  
  // Open notification access settings
  Future<void> openNotificationSettings() async {
    try {
      await _channel.invokeMethod('openNotificationSettings');
    } catch (e) {
      // Handle error
    }
  }
  
  // Check if battery optimization is ignored
  Future<bool> isBatteryOptimizationIgnored() async {
    return await Permission.ignoreBatteryOptimizations.isGranted;
  }
  
  // Request to ignore battery optimization
  Future<bool> requestIgnoreBatteryOptimization() async {
    final status = await Permission.ignoreBatteryOptimizations.request();
    return status.isGranted;
  }
  
  // Check all permissions status
  Future<Map<String, bool>> getAllPermissionsStatus() async {
    final permissions = getRequiredPermissions();
    final statuses = <String, bool>{};
    
    for (final permission in permissions) {
      statuses[permission.toString()] = await isPermissionGranted(permission);
    }
    
    statuses['notification_access'] = await isNotificationAccessGranted();
    statuses['battery_optimization'] = await isBatteryOptimizationIgnored();
    
    return statuses;
  }
  
  // Check if all permissions are granted
  Future<bool> areAllPermissionsGranted() async {
    final permissions = getRequiredPermissions();
    
    for (final permission in permissions) {
      if (!await isPermissionGranted(permission)) {
        return false;
      }
    }
    
    if (!await isNotificationAccessGranted()) {
      return false;
    }
    
    return true;
  }
}

