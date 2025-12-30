# Navigator Sender

A Flutter application that captures Google Maps navigation notifications and transmits the navigation data (directions, distances, street names, ETA) via Bluetooth Low Energy (BLE) to connected devices.

## Project Overview

This app acts as a bridge between Google Maps navigation notifications and BLE-enabled devices, allowing external hardware to receive real-time navigation instructions.

## Architecture

### Core Components

#### 1. **Services Layer**
- **NotificationService**: 
  - Listens to Google Maps notifications via Android NotificationListenerService
  - Uses native method channels for notification access checking and settings
  - Filters notifications to only process Google Maps package (`com.google.android.apps.maps`)
  - Parses notification data into structured NavigationData
  
- **BleService**: 
  - Manages BLE scanning, connection, and data transmission
  - Handles device discovery and pairing
  - Sends navigation data as JSON over BLE characteristics
  
- **BackgroundService**: 
  - Manages foreground service for continuous operation
  - Ensures app continues running in background
  
- **DataIntegrationService**: 
  - Integrates notification data with BLE transmission
  - Implements data queue for reliable delivery
  - Processes queued data when BLE connection is available
  
- **PermissionService**: 
  - Manages all required permissions (Bluetooth, Location, Notification Access)
  - Provides permission status checking and requesting

#### 2. **Providers (State Management)**
- **NotificationProvider**: Manages notification listening state and lifecycle
- **BleProvider**: Manages BLE connection state and device management
- **AppStateProvider**: Manages app-wide state including permissions and configuration

#### 3. **Screens**
- **MainScreen**: 
  - Main interface showing BLE connection status
  - Notification listening controls
  - Displays last received notification
  - **Features app lifecycle detection** to automatically re-check notification access when returning from settings
  
- **DeviceScanScreen**: BLE device scanning and connection interface
- **PermissionScreen**: Permission management and status display
- **ConfigScreen**: App configuration (BLE UUIDs, screen brightness)

#### 4. **Native Android Components**
- **MainActivity**: 
  - Handles method channels for native operations
  - Implements `checkNotificationAccess` and `openNotificationSettings`
  - Manages foreground service lifecycle
  
- **NotificationListenerService**: 
  - Android service that receives all notifications
  - Filters and forwards Google Maps notifications to Flutter
  - Uses EventChannel for real-time notification streaming
  
- **NavigationForegroundService**: 
  - Foreground service to keep app running in background
  - Required for continuous notification monitoring

## Key Features

### ✅ Implemented Features

1. **Notification Access Management**
   - Automatic detection of notification access status
   - Direct navigation to system settings when access is needed
   - **Automatic re-checking when app resumes from settings**
   - **Auto-start listening when notification access is granted**

2. **BLE Communication**
   - Device scanning and connection
   - Automatic reconnection to last connected device
   - Reliable data transmission with queue system
   - Connection status indicators

3. **Data Processing**
   - Parses Google Maps notifications to extract:
     - Turn directions (left, right, continue, etc.)
     - Distance to next turn
     - Street names
     - ETA information
   - Queues data for reliable delivery
   - JSON serialization for BLE transmission

4. **Permission Management**
   - Comprehensive permission checking
   - Guided permission requests
   - Status monitoring for all required permissions

5. **Background Operation**
   - Foreground service for continuous operation
   - Battery optimization handling
   - Persistent notification listening

## Technical Details

### Method Channels

- **Native Channel** (`com.example.navigator_sender/native`):
  - `checkNotificationAccess`: Checks if notification listener access is granted
  - `openNotificationSettings`: Opens Android notification listener settings
  - `startForegroundService`: Starts the foreground service
  - `stopForegroundService`: Stops the foreground service

- **Notification Event Channel** (`com.example.navigator_sender/notification_events`):
  - Streams notification data from native Android to Flutter
  - Real-time notification events

### Permissions Required

- **Bluetooth**: `BLUETOOTH`, `BLUETOOTH_SCAN`, `BLUETOOTH_CONNECT`, `BLUETOOTH_ADVERTISE`
- **Location**: `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION` (required for BLE scanning on Android 12+)
- **Notification Access**: System-level notification listener access (requires user to enable in system settings)
- **Foreground Service**: `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_DATA_SYNC`
- **Battery Optimization**: `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`

### Dependencies

- `flutter_blue_plus: ^1.32.0` - BLE functionality
- `permission_handler: ^11.3.1` - Permission management
- `workmanager: ^0.9.0+2` - Background tasks (updated from 0.5.2 to fix Flutter 3.29+ compatibility)
- `provider: ^6.1.2` - State management
- `shared_preferences: ^2.2.3` - Local storage

## Recent Updates

### Notification Access Fix (Latest)
- **Fixed method channel mismatch**: `NotificationService` now correctly uses `nativeChannel` instead of `notificationChannel` for access checking
- **Added app lifecycle observer**: `MainScreen` now detects when app resumes from settings
- **Automatic listening start**: When notification access is granted and user returns to app, listening automatically starts
- **Improved UX**: Better user feedback with informative messages

### Build Fix
- **Updated workmanager**: Upgraded from `^0.5.2` to `^0.9.0+2` to fix Kotlin compilation errors with Flutter 3.29+
- Resolved unresolved references to deprecated Flutter embedding APIs

## Usage Flow

1. **Initial Setup**:
   - App checks for all required permissions
   - User grants permissions through permission screen
   - User enables notification access in system settings (one-time setup)

2. **BLE Connection**:
   - User scans for BLE devices
   - Selects and connects to target device
   - Connection status is displayed

3. **Start Listening**:
   - User clicks "Start Listening" button
   - If notification access not granted, app opens system settings
   - **When user returns, app automatically detects access and starts listening**
   - Foreground service starts to keep app running

4. **Data Transmission**:
   - Google Maps navigation notifications are captured
   - Data is parsed and structured
   - Navigation data is sent via BLE to connected device
   - Queue system ensures reliable delivery

## Project Structure

```
lib/
├── main.dart                    # App entry point
├── models/                      # Data models
│   ├── app_config.dart
│   ├── ble_device.dart
│   └── navigation_data.dart
├── providers/                   # State management
│   ├── app_state_provider.dart
│   ├── ble_provider.dart
│   └── notification_provider.dart
├── screens/                     # UI screens
│   ├── main_screen.dart        # Main interface with lifecycle handling
│   ├── device_scan_screen.dart
│   ├── permission_screen.dart
│   └── config_screen.dart
├── services/                    # Business logic
│   ├── background_service.dart
│   ├── ble_service.dart
│   ├── data_integration_service.dart
│   ├── notification_service.dart
│   └── permission_service.dart
├── utils/                       # Utilities
│   ├── constants.dart
│   ├── data_queue.dart
│   └── logger.dart
└── widgets/                     # Reusable widgets
    ├── connection_status_indicator.dart
    ├── device_list_item.dart
    └── permission_card.dart

android/app/src/main/kotlin/com/example/navigator_sender/
├── MainActivity.kt              # Native Android activity
├── NotificationListenerService.kt  # Notification listener
└── NavigationForegroundService.kt  # Foreground service
```

## Development Notes

### Testing Notification Access
- Notification access requires enabling in Android system settings
- The app automatically opens settings when needed
- App lifecycle detection ensures seamless experience when returning from settings

### BLE Configuration
- Default service UUID: `0000ffe0-0000-1000-8000-00805f9b34fb`
- Default characteristic UUID: `0000ffe1-0000-1000-8000-00805f9b34fb`
- Can be configured in settings screen

### Data Format
Navigation data is transmitted as JSON with the following structure:
```json
{
  "direction": "turn right",
  "distance": "500 ft",
  "streetName": "Main St",
  "eta": "15 min",
  "title": "Navigation",
  "text": "In 500 ft, turn right onto Main St",
  "timestamp": 1234567890
}
```

## Getting Started

1. Clone the repository
2. Run `flutter pub get`
3. Ensure Android SDK is properly configured
4. Connect a physical Android device (notification listener requires real device)
5. Run `flutter run`

## Future Enhancements

- iOS support
- Multiple BLE device connections
- Notification filtering options
- Data encryption for BLE transmission
- Connection retry logic improvements
- Analytics and logging
