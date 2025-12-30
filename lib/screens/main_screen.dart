import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/ble_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/app_state_provider.dart';
import '../widgets/connection_status_indicator.dart';
import 'device_scan_screen.dart';
import 'config_screen.dart';
import 'permission_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  bool _wasCheckingNotificationAccess = false;
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }
  
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    // When app resumes, check if notification access was just granted
    if (state == AppLifecycleState.resumed && _wasCheckingNotificationAccess) {
      _wasCheckingNotificationAccess = false;
      _checkAndStartListening();
    }
  }
  
  Future<void> _checkAndStartListening() async {
    final notificationProvider = Provider.of<NotificationProvider>(context, listen: false);
    final hasAccess = await notificationProvider.checkNotificationAccess();
    
    if (hasAccess && !notificationProvider.isListening && mounted) {
      // Notification access is now granted, automatically start listening
      final success = await notificationProvider.startListening();
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Notification access enabled. Listening started.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Navigation Sender'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ConfigScreen()),
              );
            },
          ),
        ],
      ),
      body: Consumer3<BleProvider, NotificationProvider, AppStateProvider>(
        builder: (context, bleProvider, notificationProvider, appState, child) {
          // Check permissions first
          if (!appState.areAllPermissionsGranted) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.warning_amber, size: 64, color: Colors.orange),
                  const SizedBox(height: 16),
                  const Text(
                    'Permissions Required',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text('Please grant all required permissions'),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const PermissionScreen()),
                      );
                    },
                    child: const Text('Grant Permissions'),
                  ),
                ],
              ),
            );
          }
          
          return Column(
            children: [
              ConnectionStatusIndicator(
                isConnected: bleProvider.isConnected,
                deviceName: bleProvider.connectedDevice?.name,
              ),
              
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // BLE Connection Section
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Bluetooth Connection',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 16),
                              if (bleProvider.isConnected)
                                Text(
                                  'Connected to: ${bleProvider.connectedDevice?.name ?? "Unknown"}',
                                  style: const TextStyle(color: Colors.green),
                                )
                              else
                                const Text(
                                  'Not connected to any device',
                                  style: TextStyle(color: Colors.red),
                                ),
                              const SizedBox(height: 16),
                              if (bleProvider.isConnected)
                                ElevatedButton(
                                  onPressed: () => bleProvider.disconnect(),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red,
                                  ),
                                  child: const Text('Disconnect'),
                                )
                              else
                                ElevatedButton.icon(
                                  onPressed: () async {
                                    final result = await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => const DeviceScanScreen(),
                                      ),
                                    );
                                    if (result == true && context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('Device connected successfully'),
                                        ),
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.bluetooth_searching),
                                  label: const Text('Scan & Connect'),
                                ),
                            ],
                          ),
                        ),
                      ),
                      
                      const SizedBox(height: 16),
                      
                      // Notification Listening Section
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Notification Listening',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Icon(
                                    notificationProvider.isListening
                                        ? Icons.notifications_active
                                        : Icons.notifications_off,
                                    color: notificationProvider.isListening
                                        ? Colors.green
                                        : Colors.grey,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    notificationProvider.isListening
                                        ? 'Listening for Google Maps notifications'
                                        : 'Not listening',
                                    style: TextStyle(
                                      color: notificationProvider.isListening
                                          ? Colors.green
                                          : Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              if (notificationProvider.isListening)
                                ElevatedButton(
                                  onPressed: () => notificationProvider.stopListening(),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red,
                                  ),
                                  child: const Text('Stop Listening'),
                                )
                              else
                                ElevatedButton.icon(
                                  onPressed: () async {
                                    final success = await notificationProvider.startListening();
                                    if (!success && context.mounted) {
                                      setState(() {
                                        _wasCheckingNotificationAccess = true;
                                      });
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Please enable notification access in system settings. The app will automatically start listening when you return.',
                                          ),
                                          duration: Duration(seconds: 4),
                                        ),
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.play_arrow),
                                  label: const Text('Start Listening'),
                                ),
                            ],
                          ),
                        ),
                      ),
                      
                      const SizedBox(height: 16),
                      
                      // Last Notification Section
                      if (notificationProvider.lastNotification != null)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Last Notification',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                if (notificationProvider.lastNotification!.title != null)
                                  Text(
                                    'Title: ${notificationProvider.lastNotification!.title}',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                if (notificationProvider.lastNotification!.text != null)
                                  Text('Text: ${notificationProvider.lastNotification!.text}'),
                                if (notificationProvider.lastNotification!.subText != null)
                                  Text('SubText: ${notificationProvider.lastNotification!.subText}'),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

