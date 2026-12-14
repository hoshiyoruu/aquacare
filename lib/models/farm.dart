import 'package:flutter/material.dart';

class AppColors {
  static const Color darkNavy = Color(0xFF03045E);
  static const Color primaryOcean = Color(0xFF0077B6);
  static const Color aquaBlue = Color(0xFF00B4D8);
  static const Color softBackground = Color(0xFFF4F9FC);
  static const Color danger = Color(0xFFC0392B);
  static const Color caution = Color(0xFFE6A100);
  static const Color safe = Color(0xFF2ECC71);
}

BoxDecoration cardDecoration({Color? borderColor}) {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(10),
    border: Border.all(color: borderColor ?? Colors.grey.shade200),
    boxShadow: [
      BoxShadow(
        color: AppColors.primaryOcean.withValues(alpha: 0.04),
        blurRadius: 8,
        offset: const Offset(0, 3),
      ),
    ],
  );
}

enum FarmStatus {
  danger('Danger', AppColors.danger, Icons.warning_rounded,
      'Critical water quality detected. Immediate action required.'),
  caution('Caution', AppColors.caution, Icons.error_outline_rounded,
      'Some readings need attention. Please check the farm.'),
  safe('Safe', AppColors.safe, Icons.verified_user_outlined,
      'Water quality is within the safe range.');

  const FarmStatus(this.label, this.color, this.icon, this.message);

  final String label;
  final Color color;
  final IconData icon;
  final String message;
}

/// User-configured or default aquaculture safety thresholds per farm.
class FarmThresholds {
  final double doMin;
  final double phMin;
  final double phMax;
  final double waterTempMin;
  final double waterTempMax;
  final double turbidityMax;

  const FarmThresholds({
    this.doMin = 5.0,
    this.phMin = 6.5,
    this.phMax = 8.0,
    this.waterTempMin = 25.0,
    this.waterTempMax = 31.0,
    this.turbidityMax = 5.0,
  });

  factory FarmThresholds.fromMap(Map<String, double?> map) {
    return FarmThresholds(
      doMin: map['doMin'] ?? 5.0,
      phMin: map['phMin'] ?? 6.5,
      phMax: map['phMax'] ?? 8.0,
      waterTempMin: map['waterTempMin'] ?? 25.0,
      waterTempMax: map['waterTempMax'] ?? 31.0,
      turbidityMax: map['turbidityMax'] ?? 5.0,
    );
  }
}

class Farm {
  final String name;
  final String location;
  final FarmStatus status;
  final FarmThresholds thresholds;

  // null means no reading, shown as "--"
  final double? dissolvedOxygen;
  final double? ph;
  final double? turbidity;
  final double? waterTemp;
  final double? ambientTemp;
  final double? humidity;

  const Farm({
    required this.name,
    this.location = 'Sungai Udang',
    required this.status,
    this.thresholds = const FarmThresholds(),
    this.dissolvedOxygen,
    this.ph,
    this.turbidity,
    this.waterTemp,
    this.ambientTemp,
    this.humidity,
  });

  factory Farm.fromCombinedDevices({
    required String farmName,
    String location = 'Sungai Udang',
    FarmThresholds thresholds = const FarmThresholds(),
    required Map<String, dynamic> ihabStreamJson,
    required Map<String, dynamic> nihabStreamJson,
  }) {
    final ihabData = Map<String, dynamic>.from(ihabStreamJson['data'] ?? {});
    final nihabData = Map<String, dynamic>.from(nihabStreamJson['data'] ?? {});

    double? parseNullable(dynamic val) =>
        val == null ? null : double.tryParse(val.toString());

    final doVal = parseNullable(ihabData['DO']);
    final phVal = parseNullable(ihabData['water_pH']);
    final turbVal = parseNullable(nihabData['turbidity']);
    final waterTempVal =
        parseNullable(nihabData['water_temp'] ?? ihabData['water_Temp']);
    final tempVal = parseNullable(
        nihabData['temperature'] ?? ihabData['ambient_Temperature']);
    final humVal =
        parseNullable(nihabData['humidity'] ?? ihabData['ambient_Humidity']);

    return Farm(
      name: farmName,
      location: location,
      thresholds: thresholds,
      status: calculateStatus(
        thresholds: thresholds,
        doVal: doVal,
        phVal: phVal,
        turbVal: turbVal,
        waterTempVal: waterTempVal,
        tempVal: tempVal,
      ),
      dissolvedOxygen: doVal,
      ph: phVal,
      turbidity: turbVal,
      waterTemp: waterTempVal,
      ambientTemp: tempVal,
      humidity: humVal,
    );
  }

  /// Evaluates Danger / Caution / Safe using this farm's own custom thresholds.
  static FarmStatus calculateStatus({
    FarmThresholds thresholds = const FarmThresholds(),
    double? doVal,
    double? phVal,
    double? turbVal,
    double? waterTempVal,
    double? tempVal,
  }) {
    if ((doVal != null && doVal < (thresholds.doMin - 2.0)) ||
        (phVal != null &&
            (phVal < (thresholds.phMin - 0.5) ||
                phVal > (thresholds.phMax + 0.5))) ||
        (turbVal != null && turbVal > (thresholds.turbidityMax * 2.0)) ||
        (waterTempVal != null &&
            waterTempVal > (thresholds.waterTempMax + 3.0)) ||
        (tempVal != null && tempVal > 35.0)) {
      return FarmStatus.danger;
    }
    if ((doVal != null && doVal < thresholds.doMin) ||
        (phVal != null &&
            (phVal < thresholds.phMin || phVal > thresholds.phMax)) ||
        (turbVal != null && turbVal > thresholds.turbidityMax) ||
        (waterTempVal != null &&
            (waterTempVal < thresholds.waterTempMin ||
                waterTempVal > thresholds.waterTempMax)) ||
        (tempVal != null && tempVal > 32.0)) {
      return FarmStatus.caution;
    }
    return FarmStatus.safe;
  }

  List<SensorMetric> get metrics => [
        SensorMetric('Dissolved Oxygen', dissolvedOxygen, 'mg/L',
            Icons.science_outlined, const Color(0xFF2ECC71)),
        SensorMetric('pH Level', ph, '', Icons.speed_outlined,
            const Color(0xFF00A896)),
        SensorMetric('Turbidity', turbidity, 'NTU', Icons.bolt_outlined,
            const Color(0xFFC0392B)),
        SensorMetric('Water Temp', waterTemp, '°C', Icons.water_drop_outlined,
            AppColors.aquaBlue),
        SensorMetric('Ambient Temp', ambientTemp, '°C',
            Icons.thermostat_outlined, const Color(0xFF8E44AD)),
        SensorMetric('Humidity', humidity, '%', Icons.water_outlined,
            AppColors.primaryOcean),
      ];
}

class SensorMetric {
  final String title;
  final double? value;
  final String unit;
  final IconData icon;
  final Color color;

  const SensorMetric(
      this.title, this.value, this.unit, this.icon, this.color);

  String get displayValue {
    final v = value;
    if (v == null) return '--';
    return v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
  }
}

const List<Farm> sampleFarms = [
  Farm(
    name: 'Farm A',
    status: FarmStatus.danger,
    dissolvedOxygen: 2.1,
    ph: 5.2,
    turbidity: 14,
    waterTemp: 36,
    ambientTemp: 38,
    humidity: 95,
  ),
  Farm(
    name: 'Farm B',
    status: FarmStatus.caution,
    dissolvedOxygen: 4.3,
    ph: 6.2,
    turbidity: 9,
    waterTemp: 32,
    ambientTemp: 33,
    humidity: 88,
  ),
  Farm(
    name: 'Farm C',
    status: FarmStatus.safe,
    dissolvedOxygen: 6.5,
    ph: 7.4,
    turbidity: 3,
    waterTemp: 28,
    ambientTemp: 29,
    humidity: 80,
  ),
];