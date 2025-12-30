package com.example.navigator_sender

import android.content.Intent
import android.provider.Settings
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.navigator_sender/native"
    private val NOTIFICATION_CHANNEL = "com.example.navigator_sender/notification"
    private val NOTIFICATION_EVENT_CHANNEL = "com.example.navigator_sender/notification_events"
    private val TAG = "MainActivity"
    private var notificationEventSink: EventChannel.EventSink? = null
    
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // Cache the engine for NotificationListenerService
        io.flutter.embedding.engine.FlutterEngineCache.getInstance().put("main", flutterEngine)
        
        // Method channel for native operations
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startForegroundService" -> {
                    val intent = Intent(this, NavigationForegroundService::class.java)
                    if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                        startForegroundService(intent)
                    } else {
                        startService(intent)
                    }
                    result.success(true)
                }
                "stopForegroundService" -> {
                    val intent = Intent(this, NavigationForegroundService::class.java)
                    stopService(intent)
                    result.success(true)
                }
                "openNotificationSettings" -> {
                    val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                    startActivity(intent)
                    result.success(true)
                }
                "checkNotificationAccess" -> {
                    val enabledListeners = Settings.Secure.getString(
                        contentResolver,
                        "enabled_notification_listeners"
                    )
                    val packageName = packageName
                    val hasAccess = enabledListeners?.contains(packageName) == true
                    result.success(hasAccess)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
        
        // Notification channel for receiving notifications
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NOTIFICATION_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "updateNotification" -> {
                    val text = call.argument<String>("text")
                    if (text != null) {
                        // Update foreground service notification if needed
                        result.success(true)
                    } else {
                        result.error("INVALID_ARGUMENT", "Text is required", null)
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
        
        // Event channel for notification events (native -> Flutter)
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, NOTIFICATION_EVENT_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    notificationEventSink = events
                    Log.d(TAG, "Notification event channel listener attached")
                }
                
                override fun onCancel(arguments: Any?) {
                    notificationEventSink = null
                    Log.d(TAG, "Notification event channel listener cancelled")
                }
            }
        )
        
        // Store event sink in NotificationListenerService
        NotificationListenerService.setEventSinkGetter { notificationEventSink }
        
        Log.d(TAG, "Flutter engine configured")
    }
}
