import 'package:flutter/material.dart';
import '../models/farm.dart';

class PreventionAction {
  final String id;
  final String title;
  final String subtitle;
  final String priority;
  bool isCompleted;

  PreventionAction({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.priority,
    this.isCompleted = false,
  });

  Color get priorityColor {
    switch (priority) {
      case 'Urgent':
        return AppColors.danger;
      case 'High':
        return AppColors.caution;
      case 'Medium':
        return AppColors.primaryOcean;
      default:
        return AppColors.safe;
    }
  }
}

class AlgalForecastResult {
  final int riskPercent;
  final String riskLevel;
  final Color riskColor;
  final String primaryDrivers;
  final List<PreventionAction> actionPlan;

  const AlgalForecastResult({
    required this.riskPercent,
    required this.riskLevel,
    required this.riskColor,
    required this.primaryDrivers,
    required this.actionPlan,
  });
}

class AiInsightService {
  static AlgalForecastResult analyzeFarm(
    Farm farm, {
    Set<String> completedActionIds = const {},
  }) {
    int score = 12;
    final drivers = <String>[];
    final actions = <PreventionAction>[];
    final t = farm.thresholds;

    final doVal = farm.dissolvedOxygen;
    final wTemp = farm.waterTemp;
    final turb = farm.turbidity;
    final ph = farm.ph;

    // 1. Water Temperature vs farm's custom waterTempMax
    if (wTemp != null) {
      if (wTemp > t.waterTempMax + 3.0) {
        score += 28;
        drivers.add('Water Temp (${wTemp.toStringAsFixed(0)}°C)');
        actions.add(PreventionAction(
          id: '${farm.name}_water_exchange',
          title: 'Perform 15–20% cool water exchange',
          subtitle:
              'High · Lower pond temperature from ${wTemp.toStringAsFixed(0)}°C below ${t.waterTempMax.toStringAsFixed(0)}°C',
          priority: 'High',
          isCompleted:
              completedActionIds.contains('${farm.name}_water_exchange'),
        ));
      } else if (wTemp > t.waterTempMax) {
        score += 16;
        drivers.add('Warm Water (${wTemp.toStringAsFixed(0)}°C)');
        actions.add(PreventionAction(
          id: '${farm.name}_shade_exchange',
          title: 'Top up pond with fresh cooler water',
          subtitle:
              'Medium · Stabilize temperature below max ${t.waterTempMax.toStringAsFixed(0)}°C',
          priority: 'Medium',
          isCompleted:
              completedActionIds.contains('${farm.name}_shade_exchange'),
        ));
      }
    }

    // 2. Dissolved Oxygen vs farm's custom doMin
    if (doVal != null) {
      if (doVal < t.doMin - 2.0) {
        score += 30;
        drivers.add('Low DO (${doVal.toStringAsFixed(2)} mg/L)');
        actions.insert(
          0,
          PreventionAction(
            id: '${farm.name}_aerator_max',
            title: 'Activate all paddlewheel aerators immediately',
            subtitle:
                'Urgent · Boost DO from ${doVal.toStringAsFixed(2)} mg/L above ${t.doMin.toStringAsFixed(1)} mg/L',
            priority: 'Urgent',
            isCompleted:
                completedActionIds.contains('${farm.name}_aerator_max'),
          ),
        );
      } else if (doVal < t.doMin) {
        score += 16;
        drivers.add('Dipping DO (${doVal.toStringAsFixed(2)} mg/L)');
        actions.add(PreventionAction(
          id: '${farm.name}_aerator_boost',
          title: 'Run supplementary aeration for 4 hours',
          subtitle:
              'High · Raise DO toward ${t.doMin.toStringAsFixed(1)} mg/L target (${doVal.toStringAsFixed(2)} mg/L)',
          priority: 'High',
          isCompleted:
              completedActionIds.contains('${farm.name}_aerator_boost'),
        ));
      }
    }

    // 3. Turbidity vs farm's custom turbidityMax
    if (turb != null) {
      if (turb > t.turbidityMax * 2.0) {
        score += 20;
        drivers.add('High Turbidity (${turb.toStringAsFixed(0)} NTU)');
        actions.add(PreventionAction(
          id: '${farm.name}_reduce_feed',
          title: 'Reduce feeding rate by 50% for 24 hours',
          subtitle:
              'High · Cut nutrient runoff (exceeds max ${t.turbidityMax.toStringAsFixed(0)} NTU)',
          priority: 'High',
          isCompleted: completedActionIds.contains('${farm.name}_reduce_feed'),
        ));
      } else if (turb > t.turbidityMax) {
        score += 10;
        drivers.add('Turbidity (${turb.toStringAsFixed(0)} NTU)');
        actions.add(PreventionAction(
          id: '${farm.name}_probiotics',
          title: 'Apply beneficial probiotics / bio-clarifier',
          subtitle:
              'Medium · Reduce turbidity below ${t.turbidityMax.toStringAsFixed(0)} NTU (${turb.toStringAsFixed(0)} NTU)',
          priority: 'Medium',
          isCompleted: completedActionIds.contains('${farm.name}_probiotics'),
        ));
      }
    }

    // 4. pH vs farm's custom phMin / phMax
    if (ph != null && (ph < t.phMin || ph > t.phMax)) {
      score += 10;
      drivers.add('pH (${ph.toStringAsFixed(2)})');
      actions.add(PreventionAction(
        id: '${farm.name}_ph_buffer',
        title: ph < t.phMin
            ? 'Apply agricultural lime (CaCO₃) buffer'
            : 'Flush surface water & check alkalinity',
        subtitle:
            'Medium · Rebalance pH from ${ph.toStringAsFixed(2)} into ${t.phMin.toStringAsFixed(1)}–${t.phMax.toStringAsFixed(1)} band',
        priority: 'Medium',
        isCompleted: completedActionIds.contains('${farm.name}_ph_buffer'),
      ));
    }

    if (actions.isEmpty) {
      actions.addAll([
        PreventionAction(
          id: '${farm.name}_routine_check',
          title: 'Maintain normal feeding & aeration schedule',
          subtitle:
              'Routine · All readings are within ${farm.name} thresholds',
          priority: 'Routine',
          isCompleted:
              completedActionIds.contains('${farm.name}_routine_check'),
        ),
        PreventionAction(
          id: '${farm.name}_sensor_clean',
          title: 'Wipe optical turbidity & DO sensor probes',
          subtitle: 'Routine · Keep Favoriot IoT telemetry accurate',
          priority: 'Routine',
          isCompleted:
              completedActionIds.contains('${farm.name}_sensor_clean'),
        ),
      ]);
    }

    final clampedScore = score.clamp(5, 96);
    late final String level;
    late final Color color;

    if (clampedScore >= 65) {
      level = 'HIGH BLOOM';
      color = AppColors.danger;
    } else if (clampedScore >= 35) {
      level = 'MODERATE RISK';
      color = AppColors.caution;
    } else {
      level = 'LOW RISK';
      color = AppColors.safe;
    }

    return AlgalForecastResult(
      riskPercent: clampedScore,
      riskLevel: level,
      riskColor: color,
      primaryDrivers: drivers.isEmpty
          ? 'Optimal balance across DO, Temp & Turbidity'
          : drivers.join(' + '),
      actionPlan: actions,
    );
  }
}