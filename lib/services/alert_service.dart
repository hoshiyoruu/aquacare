import 'package:flutter/material.dart';
import '../models/farm.dart';

enum AlertSeverity { danger, caution }

class FarmAlert {
  final String id;
  final String farmName;
  final String title;
  final String description;
  final AlertSeverity severity;
  final DateTime timestamp;
  bool isAcknowledged;

  FarmAlert({
    required this.id,
    required this.farmName,
    required this.title,
    required this.description,
    required this.severity,
    required this.timestamp,
    this.isAcknowledged = false,
  });

  Color get color =>
      severity == AlertSeverity.danger ? AppColors.danger : AppColors.caution;

  IconData get icon => severity == AlertSeverity.danger
      ? Icons.warning_rounded
      : Icons.error_outline_rounded;

  String get timeAgo {
    final diff = DateTime.now().difference(timestamp);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mins ago';
    if (diff.inHours < 24) return '${diff.inHours} hrs ago';
    return '${diff.inDays}d ago';
  }
}

class AlertService extends ChangeNotifier {
  static final AlertService _instance = AlertService._internal();
  factory AlertService() => _instance;

  AlertService._internal() {
    refreshFromFarms(sampleFarms);
  }

  final List<FarmAlert> _alerts = [];

  List<FarmAlert> get alerts => List.unmodifiable(_alerts);
  int get unacknowledgedCount =>
      _alerts.where((a) => !a.isAcknowledged).length;

  void refreshFromFarms(List<Farm> farms) {
    final existingAckIds =
        _alerts.where((a) => a.isAcknowledged).map((a) => a.id).toSet();

    final generated = <FarmAlert>[];
    final now = DateTime.now();

    for (int i = 0; i < farms.length; i++) {
      final farm = farms[i];
      final t = farm.thresholds;
      final offset = Duration(minutes: (i * 14) + 2);

      // Dissolved Oxygen vs farm.thresholds.doMin
      if (farm.dissolvedOxygen != null && farm.dissolvedOxygen! < t.doMin) {
        final isDanger = farm.dissolvedOxygen! < (t.doMin - 2.0);
        final id = '${farm.name}_do';
        generated.add(FarmAlert(
          id: id,
          farmName: farm.name,
          title: isDanger
              ? 'Critical Low Dissolved Oxygen (${farm.dissolvedOxygen!.toStringAsFixed(2)} mg/L)'
              : 'Low Dissolved Oxygen (${farm.dissolvedOxygen!.toStringAsFixed(2)} mg/L)',
          description: isDanger
              ? 'Immediate aeration required to prevent fish hypoxia.'
              : 'Dissolved oxygen is below your ${t.doMin.toStringAsFixed(1)} mg/L threshold.',
          severity: isDanger ? AlertSeverity.danger : AlertSeverity.caution,
          timestamp: now.subtract(offset),
          isAcknowledged: existingAckIds.contains(id),
        ));
      }

      // Water Temperature vs farm.thresholds.waterTempMax
      if (farm.waterTemp != null && farm.waterTemp! > t.waterTempMax) {
        final isDanger = farm.waterTemp! > (t.waterTempMax + 3.0);
        final id = '${farm.name}_wtemp';
        generated.add(FarmAlert(
          id: id,
          farmName: farm.name,
          title: isDanger
              ? 'Extreme Water Temp (${farm.waterTemp!.toStringAsFixed(1)} °C)'
              : 'Elevated Water Temp (${farm.waterTemp!.toStringAsFixed(1)} °C)',
          description:
              'Exceeds your ${t.waterTempMax.toStringAsFixed(1)} °C limit; accelerates algal bloom growth.',
          severity: isDanger ? AlertSeverity.danger : AlertSeverity.caution,
          timestamp: now.subtract(offset + const Duration(minutes: 5)),
          isAcknowledged: existingAckIds.contains(id),
        ));
      }

      // pH Level vs farm.thresholds.phMin / phMax
      if (farm.ph != null && (farm.ph! < t.phMin || farm.ph! > t.phMax)) {
        final isDanger =
            farm.ph! < (t.phMin - 0.5) || farm.ph! > (t.phMax + 0.5);
        final id = '${farm.name}_ph';
        generated.add(FarmAlert(
          id: id,
          farmName: farm.name,
          title: 'Abnormal pH Level (${farm.ph!.toStringAsFixed(2)})',
          description: farm.ph! < t.phMin
              ? 'Below your ${t.phMin.toStringAsFixed(1)} min pH; apply agricultural lime buffer.'
              : 'Above your ${t.phMax.toStringAsFixed(1)} max pH; monitor algal photosynthesis.',
          severity: isDanger ? AlertSeverity.danger : AlertSeverity.caution,
          timestamp: now.subtract(offset + const Duration(minutes: 9)),
          isAcknowledged: existingAckIds.contains(id),
        ));
      }

      // Turbidity vs farm.thresholds.turbidityMax
      if (farm.turbidity != null && farm.turbidity! > t.turbidityMax) {
        final isDanger = farm.turbidity! > (t.turbidityMax * 2.0);
        final id = '${farm.name}_turb';
        generated.add(FarmAlert(
          id: id,
          farmName: farm.name,
          title: 'High Turbidity (${farm.turbidity!.toStringAsFixed(0)} NTU)',
          description:
              'Exceeds your ${t.turbidityMax.toStringAsFixed(0)} NTU limit; elevated algal/organic density.',
          severity: isDanger ? AlertSeverity.danger : AlertSeverity.caution,
          timestamp: now.subtract(offset + const Duration(minutes: 12)),
          isAcknowledged: existingAckIds.contains(id),
        ));
      }
    }

    generated.sort((a, b) {
      if (a.severity != b.severity) {
        return a.severity == AlertSeverity.danger ? -1 : 1;
      }
      return b.timestamp.compareTo(a.timestamp);
    });

    _alerts
      ..clear()
      ..addAll(generated);
    notifyListeners();
  }

  void acknowledgeAlert(String id) {
    final idx = _alerts.indexWhere((a) => a.id == id);
    if (idx != -1) {
      _alerts[idx].isAcknowledged = true;
      notifyListeners();
    }
  }

  void acknowledgeAll() {
    for (final a in _alerts) {
      a.isAcknowledged = true;
    }
    notifyListeners();
  }
}