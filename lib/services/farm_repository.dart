import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/farm.dart';
import '../screens/add_farm_screen.dart';
import 'favoriot_service.dart';
import 'alert_service.dart';

class FarmRepository {
  FarmRepository._();
  static final FarmRepository instance = FarmRepository._();

  final FavoriotService _favoriotService = FavoriotService(
    apiKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VybmFtZSI6ImlvdGVhbXNraWN0IiwicmVhZF93cml0ZSI6ZmFsc2UsImlhdCI6MTc5NjkwOTg2Nn0.LsT9BnC7xsILkUjbht_yO_Ny8e7sNrM4Wjmb9URMwaU',
  );

  final ValueNotifier<List<Farm>> farmsNotifier =
      ValueNotifier<List<Farm>>(sampleFarms);

  final ValueNotifier<bool> isLiveNotifier = ValueNotifier<bool>(false);

  final List<Farm> _customFarms = [];
  Timer? _pollingTimer;
  bool _isFetching = false;

  List<Farm> get farms => farmsNotifier.value;

  void startAutoSync() {
    refreshNow();
    _pollingTimer ??= Timer.periodic(
      const Duration(seconds: 15),
      (_) => refreshNow(),
    );
  }

  /// Adds a user-created farm from AddFarmScreen with its custom thresholds
  /// and broadcasts it immediately to Farms, AI Insights, and Alerts.
  void addCustomFarm(NewFarm newFarm) {
    final thresholds = FarmThresholds.fromMap(newFarm.thresholds);
    final created = Farm(
      name: newFarm.name,
      location: newFarm.location,
      thresholds: thresholds,
      status: FarmStatus.safe,
    );
    _customFarms.add(created);
    final updated = [...farmsNotifier.value, created];
    farmsNotifier.value = updated;
    AlertService().refreshFromFarms(updated);
  }

  Future<List<Farm>> refreshNow() async {
    if (_isFetching) return farmsNotifier.value;
    _isFetching = true;
    try {
      final liveFarms = await _favoriotService.fetchAllFarms();
      final combined = [...liveFarms, ..._customFarms];
      farmsNotifier.value = combined;
      isLiveNotifier.value = true;
      AlertService().refreshFromFarms(combined);
      return combined;
    } catch (e) {
      isLiveNotifier.value = false;
      rethrow;
    } finally {
      _isFetching = false;
    }
  }

  void dispose() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }
}