import 'dart:convert';
import 'dart:typed_data';

class NavigationData {
  final Uint8List? navIcon; // Byte array (vector XML or compressed bitmap)
  final String? navIconName;
  final String? title;
  final String? text;
  final String? bigText;
  final String? subText;
  final int timestamp;
  
  NavigationData({
    this.navIcon,
    this.navIconName,
    this.title,
    this.text,
    this.bigText,
    this.subText,
    required this.timestamp,
  });
  
  Map<String, dynamic> toJson() => {
    // Exclude navIcon (byte array) from JSON to keep BLE message size small
    // Only send navIconName which is a small string identifier
    if (navIconName != null) 'navIconName': navIconName,
    if (title != null) 'title': title,
    if (text != null) 'text': text,
    if (bigText != null) 'bigText': bigText,
    if (subText != null) 'subText': subText,
    'timestamp': timestamp,
  };
  
  factory NavigationData.fromNotification(Map<String, dynamic> notification) {
    // Parse Google Maps notification to extract navigation data
    final title = notification['title'] as String? ?? '';
    final text = notification['text'] as String? ?? '';
    final bigText = notification['bigText'] as String? ?? '';
    final subText = notification['subText'] as String? ?? '';
    
    // Convert base64 string to Uint8List if present
    // EventChannel sends it as base64 for serialization, we convert back to bytes
    Uint8List? navIcon;
    final navIconData = notification['navIcon'];
    if (navIconData != null) {
      if (navIconData is String) {
        // Base64 string from EventChannel
        try {
          navIcon = base64Decode(navIconData);
        } catch (e) {
          print('Error decoding base64 icon: $e');
        }
      } else if (navIconData is List) {
        // Fallback: direct list (shouldn't happen but handle it)
        navIcon = Uint8List.fromList(navIconData.cast<int>());
      } else if (navIconData is Uint8List) {
        navIcon = navIconData;
      }
    }
    
    final navIconName = notification['navIconName'] as String?;
        
    return NavigationData(
      navIcon: navIcon,
      navIconName: navIconName,
      title: title,
      text: text,
      bigText: bigText,
      subText: subText,
      timestamp: notification['timestamp'] as int? ?? DateTime.now().millisecondsSinceEpoch,
    );
  }
}

enum NavigationDataType {
  standard,
  graphic,
}

