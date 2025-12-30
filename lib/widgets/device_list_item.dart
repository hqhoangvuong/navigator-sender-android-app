import 'package:flutter/material.dart';
import '../models/ble_device.dart';

class DeviceListItem extends StatelessWidget {
  final BleDevice device;
  final VoidCallback? onTap;
  final bool isConnected;
  
  const DeviceListItem({
    super.key,
    required this.device,
    this.onTap,
    this.isConnected = false,
  });
  
  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: Icon(
          isConnected ? Icons.bluetooth_connected : Icons.bluetooth,
          color: isConnected ? Colors.blue : Colors.grey,
        ),
        title: Text(device.name),
        subtitle: Text(
          device.rssi != null ? 'RSSI: ${device.rssi} dBm' : 'No signal data',
        ),
        trailing: isConnected
            ? const Icon(Icons.check_circle, color: Colors.green)
            : const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

