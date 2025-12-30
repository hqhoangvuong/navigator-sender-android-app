import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state_provider.dart';
import '../providers/ble_provider.dart';

class ConfigScreen extends StatefulWidget {
  const ConfigScreen({super.key});
  
  @override
  State<ConfigScreen> createState() => _ConfigScreenState();
}

class _ConfigScreenState extends State<ConfigScreen> {
  late TextEditingController _serviceUuidController;
  late TextEditingController _characteristicUuidController;
  late TextEditingController _navCharacteristicUuidController;
  late TextEditingController _navGraphicCharacteristicUuidController;
  late TextEditingController _brightnessController;
  
  @override
  void initState() {
    super.initState();
    final config = context.read<AppStateProvider>().config;
    _serviceUuidController = TextEditingController(text: config.bleServiceUuid);
    _characteristicUuidController = TextEditingController(text: config.bleCharacteristicUuid);
    _navCharacteristicUuidController = TextEditingController(text: config.bleNavCharacteristicUuid);
    _navGraphicCharacteristicUuidController = TextEditingController(text: config.bleNavGraphicCharacteristicUuid);
    _brightnessController = TextEditingController(text: config.screenBrightness.toString());
  }
  
  @override
  void dispose() {
    _serviceUuidController.dispose();
    _characteristicUuidController.dispose();
    _navCharacteristicUuidController.dispose();
    _navGraphicCharacteristicUuidController.dispose();
    _brightnessController.dispose();
    super.dispose();
  }
  
  Future<void> _saveConfig() async {
    final brightness = int.tryParse(_brightnessController.text) ?? 100;
    final clampedBrightness = brightness.clamp(0, 100);
    
    await context.read<AppStateProvider>().updateConfig(
      bleServiceUuid: _serviceUuidController.text.trim(),
      bleCharacteristicUuid: _characteristicUuidController.text.trim(),
      bleNavCharacteristicUuid: _navCharacteristicUuidController.text.trim(),
      bleNavGraphicCharacteristicUuid: _navGraphicCharacteristicUuidController.text.trim(),
      screenBrightness: clampedBrightness,
    );
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Configuration saved')),
      );
      Navigator.pop(context);
    }
  }
  
  Future<void> _sendBrightnessCommand() async {
    final brightness = int.tryParse(_brightnessController.text) ?? 100;
    final clampedBrightness = brightness.clamp(0, 100);
    
    final bleProvider = context.read<BleProvider>();
    if (!bleProvider.isConnected) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Not connected to device')),
        );
      }
      return;
    }
    
    // Create JSON command for brightness
    final command = {
      'type': 'config',
      'brightness': clampedBrightness,
    };
    
    // Properly encode JSON
    final jsonString = jsonEncode(command);
    final success = await bleProvider.sendJson(jsonString);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'Brightness command sent' : 'Failed to send command'),
        ),
      );
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuration'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // BLE Configuration
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'BLE Configuration',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _serviceUuidController,
                    decoration: const InputDecoration(
                      labelText: 'Service UUID',
                      hintText: '0000ffe0-0000-1000-8000-00805f9b34fb',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _characteristicUuidController,
                    decoration: const InputDecoration(
                      labelText: 'Default Characteristic UUID',
                      hintText: '0000ffe1-0000-1000-8000-00805f9b34fb',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _navCharacteristicUuidController,
                    decoration: const InputDecoration(
                      labelText: 'Navigation Characteristic UUID',
                      hintText: '0000ffea-0000-1000-8000-00805f9b34fb',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _navGraphicCharacteristicUuidController,
                    decoration: const InputDecoration(
                      labelText: 'Navigation Graphic Characteristic UUID',
                      hintText: '0000ffeb-0000-1000-8000-00805f9b34fb',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // ESP32 Configuration
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ESP32 Configuration',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _brightnessController,
                    decoration: const InputDecoration(
                      labelText: 'Screen Brightness',
                      hintText: '0-100',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _sendBrightnessCommand,
                    icon: const Icon(Icons.send),
                    label: const Text('Send Brightness Command'),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Save Button
          ElevatedButton(
            onPressed: _saveConfig,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text('Save Configuration'),
          ),
        ],
      ),
    );
  }
}

