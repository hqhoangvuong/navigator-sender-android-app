import 'package:flutter/foundation.dart';
import '../models/app_config.dart';
import '../services/permission_service.dart';
import '../utils/constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppStateProvider with ChangeNotifier {
  final PermissionService _permissionService = PermissionService();
  AppConfig _config = AppConfig.defaultConfig;
  Map<String, bool> _permissionsStatus = {};
  bool _isInitialized = false;
  
  AppConfig get config => _config;
  Map<String, bool> get permissionsStatus => _permissionsStatus;
  bool get isInitialized => _isInitialized;
  bool get areAllPermissionsGranted {
    return _permissionsStatus.values.every((granted) => granted);
  }
  
  Future<void> initialize() async {
    await loadConfig();
    await checkPermissions();
    _isInitialized = true;
    notifyListeners();
  }
  
  Future<void> checkPermissions() async {
    _permissionsStatus = await _permissionService.getAllPermissionsStatus();
    notifyListeners();
  }
  
  Future<void> requestPermissions() async {
    await _permissionService.checkAllPermissions();
    await checkPermissions();
  }
  
  Future<void> loadConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final serviceUuid = prefs.getString(Constants.keyBleServiceUuid) ?? AppConfig.defaultServiceUuid;
      final characteristicUuid = prefs.getString(Constants.keyBleCharacteristicUuid) ?? AppConfig.defaultCharacteristicUuid;
      final navCharacteristicUuid = prefs.getString(Constants.keyBleCharacteristicNavUuid) ?? AppConfig.defaultNavCharacteristicUuid;
      final navGraphicCharacteristicUuid = prefs.getString(Constants.keyBleCharacteristicNavGraphicUuid) ?? AppConfig.defaultNavGraphicCharacteristicUuid;
      final brightness = prefs.getInt(Constants.keyScreenBrightness) ?? 100;

      _config = AppConfig(
        bleServiceUuid: serviceUuid,
        bleCharacteristicUuid: characteristicUuid,
        bleNavCharacteristicUuid: navCharacteristicUuid,
        bleNavGraphicCharacteristicUuid: navGraphicCharacteristicUuid,
        screenBrightness: brightness,
      );
      notifyListeners();
    } catch (e) {
      // Use default config on error
      _config = AppConfig.defaultConfig;
    }
  }
  
  Future<void> saveConfig(AppConfig config) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(Constants.keyBleServiceUuid, config.bleServiceUuid);
      await prefs.setString(Constants.keyBleCharacteristicUuid, config.bleCharacteristicUuid);
      await prefs.setString(Constants.keyBleCharacteristicNavUuid, config.bleNavCharacteristicUuid);
      await prefs.setString(Constants.keyBleCharacteristicNavGraphicUuid, config.bleNavGraphicCharacteristicUuid);
      await prefs.setInt(Constants.keyScreenBrightness, config.screenBrightness);
      
      _config = config;
      notifyListeners();
    } catch (e) {
      // Handle error
    }
  }
  
  Future<void> updateConfig({
    String? bleServiceUuid,
    String? bleCharacteristicUuid,
    String? bleNavCharacteristicUuid,
    String? bleNavGraphicCharacteristicUuid,
    int? screenBrightness,
  }) async {
    final newConfig = _config.copyWith(
      bleServiceUuid: bleServiceUuid,
      bleCharacteristicUuid: bleCharacteristicUuid,
      bleNavCharacteristicUuid: bleNavCharacteristicUuid,
      bleNavGraphicCharacteristicUuid: bleNavGraphicCharacteristicUuid,
      screenBrightness: screenBrightness,
    );
    await saveConfig(newConfig);
  }
}

