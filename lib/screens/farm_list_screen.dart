import 'dart:async';
import 'package:flutter/material.dart';
import '../models/farm.dart';
import '../services/farm_repository.dart';
import '../services/favoriot_service.dart';
import '../widgets/water_background.dart';
import 'farm_details_screen.dart';
import 'add_farm_screen.dart';

/// First screen of the Farm tab: a clean, minimal list of all farms.
/// Tapping a farm opens its details (FarmDetailsScreen).
class FarmListScreen extends StatefulWidget {
  const FarmListScreen({super.key});

  @override
  State<FarmListScreen> createState() => _FarmListScreenState();
}

class _FarmListScreenState extends State<FarmListScreen> {
  static const Color _blue = Color(0xFF1F4FD8);
  static const Color _navy = Color(0xFF0F2A7A);

  // Replace with your Favoriot Read-Only API Key
  final FavoriotService _favoriotService = FavoriotService(
    apiKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VybmFtZSI6ImlvdGVhbXNraWN0IiwicmVhZF93cml0ZSI6ZmFsc2UsImlhdCI6MTc5NjkwOTg2Nn0.LsT9BnC7xsILkUjbht_yO_Ny8e7sNrM4Wjmb9URMwaU',
  );

  List<Farm> _farms = sampleFarms;
  String _lastUpdated = 'Syncing...';
  Timer? _pollingTimer;

  // TODO: replace with real values once your Farm model has them
  static const String _location = 'Sungai Udang';

  @override
  void initState() {
    super.initState();
    _fetchLiveFarms();
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _fetchLiveFarms(),
    );
  }

 Future<void> _fetchLiveFarms() async {
    try {
      final liveFarms = await FarmRepository.instance.refreshNow();
      if (!mounted) return;
      setState(() {
        _farms = liveFarms;
        _lastUpdated = 'Last updated just now';
      });
    } catch (e) {
      debugPrint('Favoriot fetch error (FarmListScreen): $e');
      if (!mounted) return;
      setState(() {
        _lastUpdated = 'Offline · showing cached data';
      });
    }
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  void _openFarm(BuildContext context, Farm farm) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => FarmDetailsScreen(farm: farm)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: WaterBackground(
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: _buildHeader(context),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _fetchLiveFarms,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        children: [
                          Container(
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              padding: EdgeInsets.zero,
                              itemCount: _farms.length,
                              separatorBuilder: (_, __) => Divider(
                                height: 1,
                                thickness: 0.8,
                                indent: 68, // aligns cleanly under the text
                                endIndent: 16,
                                color: Colors.grey.shade200,
                              ),
                              itemBuilder: (context, i) =>
                                  _buildFarmRow(context, _farms[i]),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _blue.withValues(alpha: 0.5)),
          ),
          child: const Icon(Icons.set_meal_outlined, size: 30, color: _blue),
        ),
        const SizedBox(width: 14),
        const Expanded(
          child: Text(
            'Farms',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: _navy,
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.add_rounded, size: 34, color: _navy),
          tooltip: 'Add farm',
          onPressed: () async {
            final farm = await Navigator.of(context).push<NewFarm>(
              MaterialPageRoute(builder: (_) => const AddFarmScreen()),
            );
            if (farm != null && context.mounted) {
    FarmRepository.instance.addCustomFarm(farm);
    setState(() => _farms = FarmRepository.instance.farms);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${farm.name} saved with custom thresholds')),
    );
  }
          },
        ),
      ],
    );
  }

  Widget _buildFarmRow(BuildContext context, Farm farm) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openFarm(context, farm),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              // Soft circular icon badge instead of a heavy border
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _blue.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.set_meal_outlined,
                  size: 22,
                  color: _blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      farm.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _navy,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Icon(Icons.location_on_outlined,
                            size: 13, color: Colors.grey.shade500),
                        const SizedBox(width: 2),
                        Flexible(
                          child: Text(
                            '${farm.location} · $_lastUpdated',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Subtle tinted status pill
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: farm.status.color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: farm.status.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      farm.status.label,
                      style: TextStyle(
                        color: farm.status.color,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: Colors.grey.shade400,
              ),
            ],
          ),
        ),
      ),
    );
  }
}