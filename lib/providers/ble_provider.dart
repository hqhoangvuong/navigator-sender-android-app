import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/ble_device.dart';
import '../models/navigation_data.dart';
import '../services/ble_service.dart';
import '../models/app_config.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';

class BleProvider with ChangeNotifier {
  final BleService _bleService = BleService();
  List<BleDevice> _devices = [];
  BleDevice? _connectedDevice;
  bool _isScanning = false;
  bool _isConnecting = false;
  String? _error;
  StreamSubscription<BleDevice>? _deviceSubscription;
  StreamSubscription<bool>? _connectionSubscription;
  StreamSubscription<String>? _errorSubscription;
  Timer? _scanTimeoutTimer;
  
  List<BleDevice> get devices => _devices;
  BleDevice? get connectedDevice => _connectedDevice;
  bool get isScanning => _isScanning;
  bool get isConnecting => _isConnecting;
  bool get isConnected => _bleService.isConnected;
  String? get error => _error;
  
  BleProvider() {
    _setupListeners();
  }
  
  void _setupListeners() {
    _deviceSubscription = _bleService.deviceStream.listen((device) {
      final index = _devices.indexWhere((d) => d.id == device.id);
      if (index >= 0) {
        _devices[index] = device;
      } else {
        _devices.add(device);
      }
      notifyListeners();
    });
    
    _connectionSubscription = _bleService.connectionStream.listen((connected) {
      if (connected) {
        _connectedDevice = _bleService.connectedDevice != null
            ? BleDevice(
                device: _bleService.connectedDevice!,
                name: _bleService.connectedDevice!.platformName.isNotEmpty
                    ? _bleService.connectedDevice!.platformName
                    : _bleService.connectedDevice!.remoteId.toString(),
                id: _bleService.connectedDevice!.remoteId.toString(),
                isConnected: true,
              ) : null;
        notifyListeners();
      }
      else
      {
        _errorSubscription = _bleService.errorStream.listen((error) {
          // Filter out connection-related errors - these are handled in the UI
          // Connection failures for incompatible devices are expected and shouldn't show errors
          if (!error.contains('Service not found') &&
              !error.contains('Characteristic not found') &&
              !error.contains('Device incompatible')) {
            _error = error;
            notifyListeners();
          }
        });
      }
    });
  }
  
  // Start scanning for BLE devices
  // Note: serviceUuid parameter is kept for API compatibility but not used during scan
  // The service UUID is still used when connecting to verify the device has the required service
  Future<void> startScan({String? serviceUuid}) async {
    if (_isScanning) return;
    
    // Cancel any existing timeout timer
    _scanTimeoutTimer?.cancel();
    
    _isScanning = true;
    _devices.clear();
    _error = null;
    notifyListeners();
    
    try {
      // Don't pass service UUID to scan - most devices don't advertise services during scanning
      // The service UUID will be used when connecting to the device
      await _bleService.startScan();
      
      // Set up automatic timeout to stop scan after 15 seconds
      _scanTimeoutTimer = Timer(const Duration(seconds: 15), () {
        if (_isScanning) {
          stopScan();
        }
      });
    } catch (e) {
      _error = 'Failed to start scan: $e';
      _isScanning = false;
      _scanTimeoutTimer?.cancel();
      notifyListeners();
    }
  }
  
  Future<void> stopScan() async {
    if (!_isScanning) return;
    
    // Cancel the timeout timer
    _scanTimeoutTimer?.cancel();
    _scanTimeoutTimer = null;
    
    await _bleService.stopScan();
    _isScanning = false;
    notifyListeners();
  }
  
  Future<bool> connectToDevice(BleDevice device, AppConfig config) async {
    if (_isConnecting) return false;
    
    _isConnecting = true;
    _error = null; // Clear previous error
    notifyListeners();
    
    try {
      final success = await _bleService.connectToDevice(
        device.device,
        serviceUuid: config.bleServiceUuid,
        targetDefaultCharacteristicUuid: config.bleCharacteristicUuid,
        targetNavCharacteristicUuid: config.bleNavCharacteristicUuid,
        targetNavGraphicCharacteristicUuid: config.bleNavGraphicCharacteristicUuid,
      );
      
      if (success) {
        // Save connected device
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(Constants.keyLastConnectedDevice, device.id);
        _error = null; // Clear error on success
      } else {
        // Don't set error here - let the UI handle connection failure messages
        // This prevents error toasts from appearing
        _error = null;
      }
      
      _isConnecting = false;
      notifyListeners();
      return success;
    } catch (e) {
      _error = 'Failed to connect: $e';
      _isConnecting = false;
      notifyListeners();
      return false;
    }
  }
  
  Future<void> disconnect() async {
    await _bleService.disconnect();
    _connectedDevice = null;
    notifyListeners();
  }
  
  Future<bool> sendNavigationData(NavigationData data) async {
    return await _bleService.sendNavigationData(data);
  }
  
  Future<bool> sendJson(String jsonString) async {
    return await _bleService.sendJson(jsonString);
  }
  
  @override
  void dispose() {
    _scanTimeoutTimer?.cancel();
    _deviceSubscription?.cancel();
    _connectionSubscription?.cancel();
    _errorSubscription?.cancel();
    _bleService.dispose();
    super.dispose();
  }
}

