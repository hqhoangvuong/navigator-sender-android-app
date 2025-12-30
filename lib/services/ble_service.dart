import 'dart:async';
import 'dart:convert';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import '../models/ble_device.dart';
import '../models/navigation_data.dart';
import '../utils/constants.dart';

class BleService {
  static final BleService _instance = BleService._internal();
  factory BleService() => _instance;
  BleService._internal();
  
  BluetoothDevice? _connectedDevice;
  List<BluetoothCharacteristic> _writeCharacteristic = [];
  StreamSubscription<List<ScanResult>>? _scanSubscription;
  final List<BleDevice> _discoveredDevices = [];
  final StreamController<BleDevice> _deviceController = StreamController<BleDevice>.broadcast();
  final StreamController<bool> _connectionController = StreamController<bool>.broadcast();
  final StreamController<String> _errorController = StreamController<String>.broadcast();
  
  // Getters
  BluetoothDevice? get connectedDevice => _connectedDevice;
  bool get isConnected => _connectedDevice != null && _writeCharacteristic != null;
  List<BleDevice> get discoveredDevices => List.unmodifiable(_discoveredDevices);
  Stream<BleDevice> get deviceStream => _deviceController.stream;
  Stream<bool> get connectionStream => _connectionController.stream;
  Stream<String> get errorStream => _errorController.stream;
  
  // Check if Bluetooth is available
  Future<bool> isBluetoothAvailable() async {
    try {
      return await FlutterBluePlus.isSupported;
    } catch (e) {
      return false;
    }
  }
  
  // Check if Bluetooth is on
  Future<bool> isBluetoothOn() async {
    try {
      return await FlutterBluePlus.adapterState.first == BluetoothAdapterState.on;
    } catch (e) {
      return false;
    }
  }
  
  // Turn on Bluetooth
  Future<void> turnOnBluetooth() async {
    try {
      await FlutterBluePlus.turnOn();
    } catch (e) {
      _errorController.add('Failed to turn on Bluetooth: $e');
    }
  }
  
  // Start scanning for BLE devices
  // Note: serviceUuid parameter is kept for API compatibility but not used during scan
  // Most BLE devices don't advertise services during scanning - they only expose services after connection
  // The service UUID will be used when connecting to verify the device has the required service
  Future<void> startScan({String? serviceUuid}) async {
    try {
      // Check if Bluetooth is available
      if (!await isBluetoothAvailable()) {
        _errorController.add('Bluetooth is not supported on this device');
        return;
      }
      
      // Check if Bluetooth is on
      if (!await isBluetoothOn()) {
        _errorController.add('Please turn on Bluetooth');
        await turnOnBluetooth();
        // Wait a bit for Bluetooth to turn on
        await Future.delayed(const Duration(seconds: 1));
        if (!await isBluetoothOn()) {
          _errorController.add('Failed to turn on Bluetooth. Please enable it manually.');
          return;
        }
      }
      
      _discoveredDevices.clear();
      
      // Listen to scan results
      _scanSubscription?.cancel();
      _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
        for (ScanResult result in results) {
          final device = BleDevice(
            device: result.device,
            name: result.device.platformName.isNotEmpty 
                ? result.device.platformName 
                : result.device.remoteId.toString(),
            id: result.device.remoteId.toString(),
            rssi: result.rssi,
          );
          
          // Check if device already exists
          final existingIndex = _discoveredDevices.indexWhere(
            (d) => d.id == device.id
          );
          
          if (existingIndex >= 0) {
            // Update existing device with latest RSSI
            _discoveredDevices[existingIndex] = device.copyWith(rssi: result.rssi);
          } else {
            // Add new device
            _discoveredDevices.add(device);
          }
          
          _deviceController.add(device);
        }
      }, onError: (error) {
        _errorController.add('Scan error: $error');
      });
      
      // Start scan without service UUID filter
      // Most BLE devices don't advertise services during scanning
      // The service UUID will be used when connecting to verify the device has the required service
      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 15), // 15 second timeout - scan will auto-stop
      );
      
      print('BLE scan started successfully');
    } catch (e) {
      print('BLE scan error: $e');
      _errorController.add('Failed to start scan: $e');
    }
  }
  
  // Stop scanning
  Future<void> stopScan() async {
    try {
      await FlutterBluePlus.stopScan();
      _scanSubscription?.cancel();
      _scanSubscription = null;
    } catch (e) {
      _errorController.add('Failed to stop scan: $e');
    }
  }
  
  // Connect to a device
  Future<bool> connectToDevice(
    BluetoothDevice device, {
    String? serviceUuid,
    String? targetDefaultCharacteristicUuid,
    String? targetNavCharacteristicUuid,
    String? targetNavGraphicCharacteristicUuid,
  }) async {
    try {
      if (_connectedDevice != null && _connectedDevice!.remoteId == device.remoteId) {
        return true; // Already connected
      }
      
      // Disconnect previous device if any
      if (_connectedDevice != null) {
        await disconnect();
      }
      
      _connectedDevice = device;
      
      // Connect to device
      await device.connect(
        timeout: const Duration(seconds: 15),
        autoConnect: false,
      );
      
      // Discover services
      List<BluetoothService> services = await device.discoverServices();
      
      // Find the service and characteristic
      final targetServiceUuid = serviceUuid ?? Constants.defaultServiceUuid;
      final defaultCharUuid = targetDefaultCharacteristicUuid ?? Constants.targetDefaultCharacteristicUuid;
      final navCharUuid = targetNavCharacteristicUuid ?? Constants.targetNavCharacteristicUuid;
      final navGraphicCharUuid = targetNavGraphicCharacteristicUuid ?? Constants.targetNavGraphicCharacteristicUuid;
      
      BluetoothService? targetService;
      for (var service in services) {
        if (service.uuid.toString().toLowerCase() == targetServiceUuid.toLowerCase()) {
          targetService = service;
          break;
        }
      }
      
      if (targetService == null) {
        await disconnect();
        // Don't spam error messages - this is expected for incompatible devices
        // The error will be handled gracefully in the UI
        print('Service not found: $targetServiceUuid - Device may not be compatible');
        return false;
      }
      
      // Find a writable characteristic among the configured UUIDs.
      // Priority: nav -> navGraphic -> default
      for (var characteristic in targetService.characteristics) {
        final uuidStr = characteristic.uuid.toString().toLowerCase();
        if (uuidStr == navCharUuid.toLowerCase() 
            || uuidStr == navGraphicCharUuid.toLowerCase() 
            || uuidStr == defaultCharUuid.toLowerCase()) {
          if (characteristic.properties.write || characteristic.properties.writeWithoutResponse) {
            _writeCharacteristic.add(characteristic);
            break;
          }
        }
      }

      if (_writeCharacteristic.isEmpty) {
        await disconnect();
        print('None of the configured characteristics were found or writable: nav=$navCharUuid, navGraphic=$navGraphicCharUuid, default=$defaultCharUuid');
        return false;
      }
      
      // Listen to connection state
      device.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected) {
          _connectedDevice = null;
          _writeCharacteristic = [];
          _connectionController.add(false);
        } else if (state == BluetoothConnectionState.connected) {
          _connectionController.add(true);
        }
      });
      
      _connectionController.add(true);
      return true;
    } catch (e) {
      _errorController.add('Failed to connect: $e');
      _connectedDevice = null;
      _writeCharacteristic = [];
      _connectionController.add(false);
      return false;
    }
  }
  
  // Disconnect from device
  Future<void> disconnect() async {
    try {
      if (_connectedDevice != null) {
        await _connectedDevice!.disconnect();
      }
      _connectedDevice = null;
      _writeCharacteristic = [];
      _connectionController.add(false);
    } catch (e) {
      _errorController.add('Failed to disconnect: $e');
    }
  }
  
  // Send navigation data as JSON
  Future<bool> sendNavigationData(NavigationData data, [NavigationDataType type = NavigationDataType.standard]) async {
    if (!isConnected || _writeCharacteristic.isEmpty) {
      _errorController.add('Not connected to device');
      return false;
    }

    BluetoothCharacteristic? characteristic;
    switch (type) {
      case NavigationDataType.standard:
      {                
        characteristic = _writeCharacteristic.firstWhere(
        (char) => char.uuid.toString().toLowerCase() == Constants.targetNavCharacteristicUuid.toLowerCase());
        break;
      }
      case NavigationDataType.graphic:
      {
        characteristic = _writeCharacteristic.firstWhere(
          (char) => char.uuid.toString().toLowerCase() == Constants.targetNavGraphicCharacteristicUuid.toLowerCase());
        break;
      }
    }
    
    try {
      final jsonString = jsonEncode(data.toJson());
      final bytes = utf8.encode(jsonString);
      
      if (characteristic.properties.write) {
        await characteristic.write(bytes, withoutResponse: false);
      } else if (characteristic.properties.writeWithoutResponse) {
        await characteristic.write(bytes, withoutResponse: true);
      } else {
        _errorController.add('Characteristic is not writable');
        return false;
      }
      
      return true;
    } catch (e) {
      _errorController.add('Failed to send data: $e');
      return false;
    }
  }
  
  // Send raw JSON string
  Future<bool> sendJson(String jsonString) async {
    if (!isConnected || _writeCharacteristic.isEmpty) {
      _errorController.add('Not connected to device');
      return false;
    }
    
    try {
      final bytes = utf8.encode(jsonString);
      BluetoothCharacteristic? characteristic = _writeCharacteristic.firstWhere((char) => 
        char.uuid.toString().toLowerCase() == Constants.targetDefaultCharacteristicUuid.toLowerCase());

      if (characteristic.properties.write) {
        await characteristic.write(bytes, withoutResponse: false);
      } else if (characteristic.properties.writeWithoutResponse) {
        await characteristic.write(bytes, withoutResponse: true);
      } else {
        _errorController.add('Characteristic is not writable');
        return false;
      }
      
      return true;
    } catch (e) {
      _errorController.add('Failed to send JSON: $e');
      return false;
    }
  }
  
  // Cleanup
  void dispose() {
    _scanSubscription?.cancel();
    _deviceController.close();
    _connectionController.close();
    _errorController.close();
    disconnect();
  }
}

