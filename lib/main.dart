import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/app_state_provider.dart';
import 'providers/ble_provider.dart';
import 'providers/notification_provider.dart';
import 'screens/main_screen.dart';
import 'services/data_integration_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppStateProvider()..initialize()),
        ChangeNotifierProvider(create: (_) => BleProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
      ],
      child: MaterialApp(
        title: 'Navigation Sender',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
          useMaterial3: true,
        ),
        home: const AppWrapper(),
      ),
    );
  }
}

class AppWrapper extends StatefulWidget {
  const AppWrapper({super.key});

  @override
  State<AppWrapper> createState() => _AppWrapperState();
}

class _AppWrapperState extends State<AppWrapper> {
  DataIntegrationService? _dataIntegrationService;

  @override
  Widget build(BuildContext context) {
    // Initialize data integration service when providers are available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _dataIntegrationService ??= DataIntegrationService(
          bleProvider: context.read<BleProvider>(),
          notificationProvider: context.read<NotificationProvider>(),
        );
    });
    
    return const MainScreen();
  }
  
  @override
  void dispose() {
    _dataIntegrationService?.dispose();
    super.dispose();
  }
}
