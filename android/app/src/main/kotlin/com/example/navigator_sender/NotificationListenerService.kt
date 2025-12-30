package com.example.navigator_sender

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.graphics.drawable.Icon
import android.graphics.drawable.VectorDrawable
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Base64
import android.util.Log
import io.flutter.plugin.common.EventChannel
import java.io.ByteArrayOutputStream
import java.io.InputStream

class NotificationListenerService : NotificationListenerService() {
    private val TAG = "NotificationListener"
    private var eventSink: EventChannel.EventSink? = null
    
    companion object {
        private var eventSinkGetter: (() -> EventChannel.EventSink?)? = null
        
        fun setEventSinkGetter(getter: () -> EventChannel.EventSink?) {
            eventSinkGetter = getter
        }
    }
    
    override fun onCreate() {
        super.onCreate()
        Log.d(TAG, "NotificationListenerService created")
    }
    
    override fun onNotificationPosted(sbn: StatusBarNotification) {
        super.onNotificationPosted(sbn)
        
        val packageName = sbn.packageName
        Log.d(TAG, "Notification received from: $packageName")
        
        // Only process Google Maps notifications
        if (packageName == "com.google.android.apps.maps") {
            val notification = sbn.notification
            val extras = notification.extras
            
            // Extract notification data
            val title = extras?.getCharSequence("android.title")?.toString() ?: ""
            val text = extras?.getCharSequence("android.text")?.toString() ?: ""
            val bigText = extras?.getCharSequence("android.bigText")?.toString() ?: ""
            val subText = extras?.getCharSequence("android.subText")?.toString() ?: ""
            
            // Try to extract additional information from notification extras
            // Google Maps may store additional data in custom keys
            val infoText = extras?.getCharSequence("android.infoText")?.toString() ?: ""
            val summaryText = extras?.getCharSequence("android.summaryText")?.toString() ?: ""
            
            // Get all available keys for debugging (can be removed in production)
            val allKeys = extras?.keySet()
            Log.d(TAG, "Google Maps notification - Title: $title, Text: $text, BigText: $bigText, SubText: $subText")
            Log.d(TAG, "Available notification keys: ${allKeys?.joinToString()}")
            
            // Extract notification icon and icon name
            val iconData = extractNotificationIcon(notification)
            
            // Get event sink and send to Flutter
            eventSink = eventSinkGetter?.invoke()
            val notificationMap = mutableMapOf<String, Any>(
                "packageName" to packageName,
                "title" to title,
                "text" to text,
                "bigText" to bigText,
                "subText" to subText,
                "infoText" to infoText,
                "summaryText" to summaryText,
                "timestamp" to sbn.postTime
            )
            if (iconData != null) {
                // Convert byte array to base64 for EventChannel serialization
                // Flutter will convert it back to Uint8List
                val base64Icon = Base64.encodeToString(iconData, Base64.NO_WRAP)
                notificationMap["navIcon"] = base64Icon
            }
            eventSink?.success(notificationMap)
        }
    }
    
    override fun onNotificationRemoved(sbn: StatusBarNotification) {
        super.onNotificationRemoved(sbn)
        // Handle notification removal if needed
    }
    
    override fun onListenerConnected() {
        super.onListenerConnected()
        Log.d(TAG, "Notification listener connected")
    }
    
    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        Log.d(TAG, "Notification listener disconnected")
    }
    
    /**
     * Extract notification icon and convert to byte array
     * Tries to extract vector data if available, otherwise uses compressed bitmap
     * Also extracts the original icon name if available
     * Tries large icon first, then falls back to small icon
     * Returns a Pair of (byteArray, iconName)
     */
    private fun extractNotificationIcon(notification: android.app.Notification): ByteArray? {
        try {
            // Try to get large icon first (usually higher quality)
            val largeIcon = notification.getLargeIcon()
            if (largeIcon != null) {
                val iconBytes = extractIconBytes(largeIcon)
                return iconBytes;
            }
            
            // Fall back to small icon
            val smallIcon = notification.getSmallIcon()
            if (smallIcon != null) {
                val iconBytes = extractIconBytes(smallIcon)
                return iconBytes;
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error extracting notification icon: ${e.message}")
        }
        return null
    }
    
    /**
     * Extract icon as byte array, trying vector data first, then compressed bitmap
     */
    private fun extractIconBytes(icon: Icon): ByteArray? {
        return try {
            when (icon.type) {
                Icon.TYPE_BITMAP -> {
                    // For bitmap icons, compress to PNG/WebP
                    val bitmap = iconToBitmap(icon)
                    return bitmap?.let { compressBitmap(it) }
                }
                Icon.TYPE_DATA -> {
                    // For data icons, try to get raw data via reflection, or convert to bitmap
                    try {
                        // Try to access dataBytes via reflection (may not be accessible)
                        val method = icon.javaClass.getMethod("getDataBytes")
                        val dataBytes = method.invoke(icon) as? ByteArray
                        if (dataBytes != null) {
                            return dataBytes
                        }
                    } catch (e: Exception) {
                        Log.d(TAG, "Could not access dataBytes, converting to bitmap: ${e.message}")
                    }
                    // Fallback: convert to bitmap
                    val drawable = icon.loadDrawable(applicationContext)
                    if (drawable != null) {
                        val bitmap = drawableToBitmap(drawable)
                        return bitmap?.let { compressBitmap(it) }
                    }
                    null
                }
                else -> null
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error extracting icon bytes: ${e.message}")
            null
        }
    }
    
    /**
     * Convert Drawable to Bitmap
     */
    private fun drawableToBitmap(drawable: Drawable): Bitmap? {
        return try {
            if (drawable is BitmapDrawable) {
                return drawable.bitmap
            }
            
            // If it's not a BitmapDrawable, convert it
            val bitmap = if (drawable.intrinsicWidth > 0 && drawable.intrinsicHeight > 0) {
                Bitmap.createBitmap(
                    drawable.intrinsicWidth,
                    drawable.intrinsicHeight,
                    Bitmap.Config.ARGB_8888
                )
            } else {
                // Default size if intrinsic dimensions are not available
                Bitmap.createBitmap(64, 64, Bitmap.Config.ARGB_8888)
            }
            
            val canvas = Canvas(bitmap)
            drawable.setBounds(0, 0, canvas.width, canvas.height)
            drawable.draw(canvas)
            bitmap
        } catch (e: Exception) {
            Log.e(TAG, "Error converting drawable to bitmap: ${e.message}")
            null
        }
    }
    
    /**
     * Compress bitmap to PNG bytes with reasonable quality/size balance
     */
    private fun compressBitmap(bitmap: Bitmap): ByteArray? {
        return try {
            val outputStream = ByteArrayOutputStream()
            // Use PNG for lossless compression, or WebP for better compression
            // WebP typically gives 25-35% better compression than PNG
            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.R) {
                bitmap.compress(Bitmap.CompressFormat.WEBP_LOSSLESS, 100, outputStream)
            } else {
                // Fallback to PNG for older Android versions
                bitmap.compress(Bitmap.CompressFormat.PNG, 100, outputStream)
            }
            outputStream.toByteArray()
        } catch (e: Exception) {
            Log.e(TAG, "Error compressing bitmap: ${e.message}")
            null
        }
    }

    
    /**
     * Convert Icon to Bitmap (fallback method)
     */
    private fun iconToBitmap(icon: Icon): Bitmap? {
        val drawable = icon.loadDrawable(applicationContext) ?: return null
        return drawableToBitmap(drawable)
    }
}

