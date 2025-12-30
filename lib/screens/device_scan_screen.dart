import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/ble_provider.dart';
import '../widgets/device_list_item.dart';
import '../providers/app_state_provider.dart';

class DeviceScanScreen extends StatefulWidget {
  const DeviceScanScreen({super.key});
  
  @override
  State<DeviceScanScreen> createState() => _DeviceScanScreenState();
}

class _DeviceScanScreenState extends State<DeviceScanScreen> {
  String? _lastShownError;
  BleProvider? _bleProvider;
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startScan();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Cache the provider so we don't need to look it up via `context` in dispose()
    _bleProvider ??= context.read<BleProvider>();
  }
  
  Future<void> _startScan() async {
    // Don't filter by service UUID during scan - most devices don't advertise services
    // The service UUID will be used when connecting to the device
    final provider = _bleProvider ?? context.read<BleProvider>();
    await provider.startScan();
  }
  
  Future<void> _stopScan() async {
    final provider = _bleProvider ?? context.read<BleProvider>();
    await provider.stopScan();
  }
  
  Future<void> _connectToDevice(device) async {
    final bleProvider = context.read<BleProvider>();
    final appState = context.read<AppStateProvider>();
    
    // Clear any previous error to prevent showing old errors
    _lastShownError = null;
    
    final success = await bleProvider.connectToDevice(device, appState.config);
    
    if (success && mounted) {
      Navigator.of(context).pop(true);
    } else if (mounted) {
      // Show user-friendly error message for connection failures
      // Since we're not setting errors in the provider for connection failures,
      // we show a generic but helpful message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This device is not compatible. Please select a device with the required service.'),
          duration: Duration(seconds: 4),
        ),
      );
    }
  }
  
  @override
  void dispose() {
    // Avoid using `context` here (deactivated). Use cached provider instead.
    _bleProvider?.stopScan();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan for Devices'),
        actions: [
          Consumer<BleProvider>(
            builder: (context, bleProvider, child) {
              if (bleProvider.isScanning) {
                return IconButton(
                  icon: const Icon(Icons.stop),
                  onPressed: _stopScan,
                  tooltip: 'Stop Scan',
                );
              } else {
                return IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _startScan,
                  tooltip: 'Start Scan',
                );
              }
            },
          ),
        ],
      ),
      body: Consumer<BleProvider>(
        builder: (context, bleProvider, child) {
          if (bleProvider.isScanning && bleProvider.devices.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  const Text(
                    'Scanning for devices...',
                    style: TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Found: ${bleProvider.devices.length}',
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }
          
          if (bleProvider.devices.isEmpty && !bleProvider.isScanning) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.bluetooth_disabled, size: 64, color: Colors.grey),
                    const SizedBox(height: 16),
                    const Text(
                      'No devices found',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Make sure:\n• Bluetooth is enabled\n• Location services are enabled\n• Devices are nearby and powered on',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: _startScan,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Scan Again'),
                    ),
                    if (bleProvider.error != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Text(
                          bleProvider.error!,
                          style: TextStyle(color: Colors.red.shade700),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }
          
          // Show error only once and only for scanning/Bluetooth errors, not connection errors
          // Connection errors are handled in _connectToDevice method
          if (bleProvider.error != null && 
              bleProvider.error != _lastShownError &&
              !bleProvider.error!.contains('Service not found') &&
              !bleProvider.error!.contains('Characteristic not found') &&
              !bleProvider.error!.contains('Device incompatible')) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && bleProvider.error == _lastShownError) return;
              _lastShownError = bleProvider.error;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(bleProvider.error!),
                  backgroundColor: Colors.red,
                  duration: const Duration(seconds: 3),
                ),
              );
            });
          }
          
          return Column(
            children: [
              if (bleProvider.isScanning)
                Container(
                  padding: const EdgeInsets.all(12),
                  color: Colors.blue.shade50,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Scanning... Found ${bleProvider.devices.length} device(s)',
                        style: TextStyle(color: Colors.blue.shade700),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: ListView.builder(
                  itemCount: bleProvider.devices.length,
                  itemBuilder: (context, index) {
                    final device = bleProvider.devices[index];
                    return DeviceListItem(
                      device: device,
                      isConnected: bleProvider.connectedDevice?.id == device.id,
                      onTap: () => _connectToDevice(device),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

