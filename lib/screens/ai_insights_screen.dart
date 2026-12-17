import 'dart:math';
import 'package:flutter/material.dart';
import '../models/farm.dart';
import '../services/farm_repository.dart';
import '../services/ai_insight_service.dart';
import '../services/alert_service.dart';
import '../widgets/water_background.dart';
import 'alerts_screen.dart';

/// Combines Feature 7 (Algal Bloom Forecasting) and Feature 8 (AI Prevention Action Plan)
/// in the 3rd tab of MainShell, synced with live Favoriot readings via FarmRepository.
class AiInsightsScreen extends StatefulWidget {
  final List<Farm>? farms;

  const AiInsightsScreen({super.key, this.farms});

  @override
  State<AiInsightsScreen> createState() => _AiInsightsScreenState();
}

class _AiInsightsScreenState extends State<AiInsightsScreen> {
  static const Color _navy = Color(0xFF0F2A7A);
  static const Color _blue = Color(0xFF1F4FD8);

  final AlertService _alertService = AlertService();
  String _selectedFarmName = 'Farm A';
  final Set<String> _completedActionIds = {};

  @override
  void initState() {
    super.initState();
    final initialList = widget.farms ?? FarmRepository.instance.farms;
    if (initialList.isNotEmpty) {
      _selectedFarmName = initialList.first.name;
    }
    FarmRepository.instance.startAutoSync();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<Farm>>(
      valueListenable: FarmRepository.instance.farmsNotifier,
      builder: (context, liveFarms, _) {
        final activeFarms = widget.farms ?? liveFarms;
        final selectedFarm = activeFarms.firstWhere(
          (f) => f.name == _selectedFarmName,
          orElse: () => activeFarms.first,
        );

        final forecast = AiInsightService.analyzeFarm(
          selectedFarm,
          completedActionIds: _completedActionIds,
        );
        final doneCount =
            forecast.actionPlan.where((a) => a.isCompleted).length;

        return WaterBackground(
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: _buildHeader(activeFarms),
                    ),
                    _buildFarmSelectorRow(activeFarms, selectedFarm),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: () => FarmRepository.instance.refreshNow(),
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                          children: [
                            _buildForecastCard(forecast),
                            const SizedBox(height: 22),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'AI Prevention Action Plan ($doneCount/${forecast.actionPlan.length} Done)',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: _navy,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            for (final action in forecast.actionPlan)
                              _buildActionCard(action),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(List<Farm> activeFarms) {
    return Row(
      children: [
        const Text(
          'AI Insights',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.darkNavy,
          ),
        ),
        const SizedBox(width: 6),
        const Icon(Icons.auto_awesome, color: _blue, size: 22),
        const SizedBox(width: 8),
        ValueListenableBuilder<bool>(
          valueListenable: FarmRepository.instance.isLiveNotifier,
          builder: (context, isLive, _) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: (isLive ? AppColors.safe : Colors.orange)
                    .withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.circle,
                    size: 7,
                    color: isLive ? AppColors.safe : Colors.orange,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    isLive ? 'LIVE Favoriot' : 'Syncing...',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: isLive
                          ? const Color(0xFF15803D)
                          : Colors.orange.shade800,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const Spacer(),
        AnimatedBuilder(
          animation: _alertService,
          builder: (context, _) {
            final unread = _alertService.unacknowledgedCount;
            return IconButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AlertsScreen(farms: widget.farms),
                  ),
                );
              },
              tooltip: 'Notifications & Alerts',
              icon: Badge(
                isLabelVisible: unread > 0,
                label: Text('$unread'),
                child: const Icon(
                  Icons.notifications_none_rounded,
                  size: 30,
                  color: AppColors.darkNavy,
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildFarmSelectorRow(List<Farm> activeFarms, Farm selectedFarm) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: selectedFarm.name,
                isDense: true,
                icon: const Icon(Icons.arrow_drop_down, color: _navy),
                items: activeFarms.map((f) {
                  return DropdownMenuItem<String>(
                    value: f.name,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: f.status.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${f.name} (${f.status.label})',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _navy,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedFarmName = val);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForecastCard(AlgalForecastResult forecast) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16), // 
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.16),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),

      child: Column(
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'ALGAL BLOOM FORECAST (Next 24h)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.4,
                color: _navy,
              ),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: 220,
            height: 120,
            child: CustomPaint(
              painter: _RiskGaugePainter(
                percent: forecast.riskPercent / 100.0,
                activeColor: forecast.riskColor,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '${forecast.riskPercent}% RISK',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: forecast.riskColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.warning_rounded,
                          size: 14, color: forecast.riskColor),
                      const SizedBox(width: 4),
                      Text(
                        forecast.riskLevel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: forecast.riskColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F6FB),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Drivers: ${forecast.primaryDrivers}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _navy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard(PreventionAction action) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16), 
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.10),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: CheckboxListTile(
          value: action.isCompleted,
          activeColor: _blue,
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25), // Match container radius
          ),
          onChanged: (checked) {
            setState(() {
              if (checked == true) {
                _completedActionIds.add(action.id);
              } else {
                _completedActionIds.remove(action.id);
              }
            });
          },
          title: Text(
            action.title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: _navy,
              decoration:
                  action.isCompleted ? TextDecoration.lineThrough : null,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              action.subtitle,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
          ),
        ),
      ),
    );
  }
}

class _RiskGaugePainter extends CustomPainter {
  final double percent;
  final Color activeColor;

  _RiskGaugePainter({required this.percent, required this.activeColor});

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = 18.0;
    final center = Offset(size.width / 2, size.height - 10);
    final radius = min(size.width / 2, size.height) - strokeWidth / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = Colors.grey.shade200
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    final progressPaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    // Semi-circle from 180 deg (pi) to 360 deg (2*pi)
    canvas.drawArc(rect, pi, pi, false, trackPaint);
    canvas.drawArc(rect, pi, pi * percent.clamp(0.0, 1.0), false, progressPaint);
  }

  @override
  bool shouldRepaint(covariant _RiskGaugePainter old) =>
      old.percent != percent || old.activeColor != activeColor;
}