import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class BleDevice {
  final BluetoothDevice device;
  final String name;
  final String id;
  final bool isConnected;
  final int? rssi;
  
  BleDevice({
    required this.device,
    required this.name,
    required this.id,
    this.isConnected = false,
    this.rssi,
  });
  
  BleDevice copyWith({
    BluetoothDevice? device,
    String? name,
    String? id,
    bool? isConnected,
    int? rssi,
  }) {
    return BleDevice(
      device: device ?? this.device,
      name: name ?? this.name,
      id: id ?? this.id,
      isConnected: isConnected ?? this.isConnected,
      rssi: rssi ?? this.rssi,
    );
  }
}

