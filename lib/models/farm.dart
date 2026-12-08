import 'package:flutter/material.dart';

// Shared colour palette (taken from your current app)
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

class Farm {
  final String name;

  // Set by hand for sample data. Later, calculate it from your thresholds.
  final FarmStatus status;

  // null means no reading, shown as "--"
  final double? dissolvedOxygen;
  final double? ph;
  final double? turbidity;
  final double? waterTemp;
  final double? ambientTemp;
  final double? humidity;

  const Farm({
    required this.name,
    required this.status,
    this.dissolvedOxygen,
    this.ph,
    this.turbidity,
    this.waterTemp,
    this.ambientTemp,
    this.humidity,
  });

  // The 6 parameters shown on the Home and Farm details screens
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

// SAMPLE DATA ONLY - replace with Favoriot readings later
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