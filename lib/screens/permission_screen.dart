import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state_provider.dart';
import '../services/permission_service.dart';
import '../widgets/permission_card.dart';

class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});
  
  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  final PermissionService _permissionService = PermissionService();
  bool _isLoading = false;
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppStateProvider>().checkPermissions();
    });
  }
  
  Future<void> _requestAllPermissions() async {
    setState(() => _isLoading = true);
    await context.read<AppStateProvider>().requestPermissions();
    setState(() => _isLoading = false);
  }
  
  Future<void> _requestNotificationAccess() async {
    await _permissionService.openNotificationSettings();
  }
  
  Future<void> _requestBatteryOptimization() async {
    await _permissionService.requestIgnoreBatteryOptimization();
    await context.read<AppStateProvider>().checkPermissions();
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Permissions'),
      ),
      body: Consumer<AppStateProvider>(
        builder: (context, appState, child) {
          final permissions = appState.permissionsStatus;
          
          return ListView(
            children: [
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'This app requires the following permissions to function properly:',
                  style: TextStyle(fontSize: 16),
                ),
              ),
              
              PermissionCard(
                title: 'Bluetooth',
                description: 'Required to scan and connect to BLE devices',
                isGranted: permissions['Permission.bluetooth'] ?? false,
                onRequest: _requestAllPermissions,
              ),
              
              PermissionCard(
                title: 'Bluetooth Scan',
                description: 'Required to discover nearby BLE devices',
                isGranted: permissions['Permission.bluetoothScan'] ?? false,
                onRequest: _requestAllPermissions,
              ),
              
              PermissionCard(
                title: 'Bluetooth Connect',
                description: 'Required to connect to BLE devices',
                isGranted: permissions['Permission.bluetoothConnect'] ?? false,
                onRequest: _requestAllPermissions,
              ),
              
              PermissionCard(
                title: 'Location',
                description: 'Required for BLE scanning on Android 12+',
                isGranted: permissions['Permission.location'] ?? false,
                onRequest: _requestAllPermissions,
              ),
              
              PermissionCard(
                title: 'Notification Access',
                description: 'Required to read Google Maps navigation notifications. Please enable in system settings.',
                isGranted: permissions['notification_access'] ?? false,
                onRequest: _requestNotificationAccess,
              ),
              
              PermissionCard(
                title: 'Battery Optimization',
                description: 'Recommended to prevent the app from being killed in background',
                isGranted: permissions['battery_optimization'] ?? false,
                onRequest: _requestBatteryOptimization,
              ),
              
              if (_isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: CircularProgressIndicator(),
                  ),
                ),
              
              if (appState.areAllPermissionsGranted)
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Continue'),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

