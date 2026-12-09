import 'package:flutter/material.dart';
import '../models/farm.dart';
import '../widgets/water_background.dart';
import 'farm_details_screen.dart';
import 'add_farm_screen.dart';

/// First screen of the Farm tab: a clean, minimal list of all farms.
/// Tapping a farm opens its details (FarmDetailsScreen).
class FarmListScreen extends StatelessWidget {
  const FarmListScreen({super.key});

  static const Color _blue = Color(0xFF1F4FD8);
  static const Color _navy = Color(0xFF0F2A7A);

  // TODO: replace with real values once your Farm model has them
  static const String _location = 'Sungai Udang';
  static const String _lastUpdated = 'Last updated 2 mins ago';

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
                            itemCount: sampleFarms.length,
                            separatorBuilder: (_, __) => Divider(
                              height: 1,
                              thickness: 0.8,
                              indent: 68, // aligns cleanly under the text
                              endIndent: 16,
                              color: Colors.grey.shade200,
                            ),
                            itemBuilder: (context, i) =>
                                _buildFarmRow(context, sampleFarms[i]),
                          ),
                        ),
                      ],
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
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${farm.name} entered (not saved yet)'),
                ),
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
                            '$_location · $_lastUpdated',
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