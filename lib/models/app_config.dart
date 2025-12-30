class AppConfig {
  final String bleServiceUuid;
  final String bleCharacteristicUuid;
  final String bleNavCharacteristicUuid;
  final String bleNavGraphicCharacteristicUuid;
  final int screenBrightness;
  
  AppConfig({
    required this.bleServiceUuid,
    required this.bleCharacteristicUuid,
    required this.bleNavCharacteristicUuid,
    required this.bleNavGraphicCharacteristicUuid,
    this.screenBrightness = 100,
  });
  
  Map<String, dynamic> toJson() => {
    'bleServiceUuid': bleServiceUuid,
    'bleCharacteristicUuid': bleCharacteristicUuid,
    'bleNavCharacteristicUuid': bleNavCharacteristicUuid,
    'bleNavGraphicCharacteristicUuid': bleNavGraphicCharacteristicUuid,
    'screenBrightness': screenBrightness,
  };
  
  factory AppConfig.fromJson(Map<String, dynamic> json) => AppConfig(
    bleServiceUuid: json['bleServiceUuid'] as String,
    bleCharacteristicUuid: json['bleCharacteristicUuid'] as String,
    bleNavCharacteristicUuid: json['bleNavCharacteristicUuid'] as String,
    bleNavGraphicCharacteristicUuid: json['bleNavGraphicCharacteristicUuid'] as String,
    screenBrightness: json['screenBrightness'] as int? ?? 100,
  );
  
  AppConfig copyWith({
    String? bleServiceUuid,
    String? bleCharacteristicUuid,
    String? bleNavCharacteristicUuid,
    String? bleNavGraphicCharacteristicUuid,
    int? screenBrightness,
  }) {
    return AppConfig(
      bleServiceUuid: bleServiceUuid ?? this.bleServiceUuid,
      bleCharacteristicUuid: bleCharacteristicUuid ?? this.bleCharacteristicUuid,
      bleNavCharacteristicUuid: bleNavCharacteristicUuid ?? this.bleNavCharacteristicUuid,
      bleNavGraphicCharacteristicUuid: bleNavGraphicCharacteristicUuid ?? this.bleNavGraphicCharacteristicUuid,
      screenBrightness: screenBrightness ?? this.screenBrightness,
    );
  }
  
  // Default values
  static const String defaultServiceUuid = '0000ffe0-0000-1000-8000-00805f9b34fb';
  static const String defaultCharacteristicUuid = '0000ffe1-0000-1000-8000-00805f9b34fb';
  static const String defaultNavCharacteristicUuid = '0000ffea-0000-1000-8000-00805f9b34fb';
  static const String defaultNavGraphicCharacteristicUuid = '0000ffeb-0000-1000-8000-00805f9b34fb';
  
  static AppConfig get defaultConfig => AppConfig(
    bleServiceUuid: defaultServiceUuid,
    bleCharacteristicUuid: defaultCharacteristicUuid,
    bleNavCharacteristicUuid: defaultNavCharacteristicUuid,
    bleNavGraphicCharacteristicUuid: defaultNavGraphicCharacteristicUuid,
  );
}

