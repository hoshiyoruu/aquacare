import 'package:flutter/material.dart';
import '../models/farm.dart';
import '../services/farm_repository.dart';
import '../services/alert_service.dart';
import '../widgets/water_background.dart';

class AlertsScreen extends StatefulWidget {
  final List<Farm>? farms;

  const AlertsScreen({super.key, this.farms});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  static const Color _navy = Color(0xFF0F2A7A);
  static const Color _blue = Color(0xFF1F4FD8);

  final AlertService _alertService = AlertService();
  bool _showActiveOnly = false;

  @override
  void initState() {
    super.initState();
    final initialFarms = widget.farms ?? FarmRepository.instance.farms;
    _alertService.refreshFromFarms(initialFarms);
    FarmRepository.instance.startAutoSync();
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
              child: AnimatedBuilder(
                animation: _alertService,
                builder: (context, _) {
                  final allAlerts = _alertService.alerts;
                  final displayed = _showActiveOnly
                      ? allAlerts.where((a) => !a.isAcknowledged).toList()
                      : allAlerts;

                  return Column(
                    children: [
                      _buildHeader(allAlerts.isNotEmpty),
                      _buildFilterChips(allAlerts.length),
                      Expanded(
                        child: RefreshIndicator(
                          onRefresh: () => FarmRepository.instance.refreshNow(),
                          child: displayed.isEmpty
                              ? ListView(
                                  children: [
                                    const SizedBox(height: 140),
                                    _buildEmptyState(),
                                  ],
                                )
                              : ListView.builder(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 8, 16, 24),
                                  itemCount: displayed.length,
                                  itemBuilder: (context, index) =>
                                      _buildAlertCard(displayed[index]),
                                ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool hasAlerts) {
    final canPop = Navigator.of(context).canPop();
    return Padding(
      padding: EdgeInsets.fromLTRB(canPop ? 4 : 16, 10, 12, 4),
      child: Row(
        children: [
          if (canPop)
            IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              icon: const Icon(Icons.arrow_back_ios_new_rounded,
                  size: 20, color: _navy),
              onPressed: () => Navigator.of(context).pop(),
            ),
          const Flexible(
            child: Text(
              'Notifications & Alerts',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: _navy,
              ),
            ),
          ),
          const SizedBox(width: 6),
          ValueListenableBuilder<bool>(
            valueListenable: FarmRepository.instance.isLiveNotifier,
            builder: (context, isLive, _) {
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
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
          const SizedBox(width: 4),
          if (hasAlerts && _alertService.unacknowledgedCount > 0)
            TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: _alertService.acknowledgeAll,
              child: const Text(
                'Mark all read',
                style: TextStyle(
                  color: _blue,
                  fontWeight: FontWeight.bold,
                  fontSize: 12.5,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(int totalCount) {
    final unread = _alertService.unacknowledgedCount;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          ChoiceChip(
            label: Text('All ($totalCount)'),
            selected: !_showActiveOnly,
            selectedColor: _blue,
            labelStyle: TextStyle(
              color: !_showActiveOnly ? Colors.white : _navy,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
            onSelected: (_) => setState(() => _showActiveOnly = false),
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: Text('Unread ($unread)'),
            selected: _showActiveOnly,
            selectedColor: _blue,
            labelStyle: TextStyle(
              color: _showActiveOnly ? Colors.white : _navy,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
            onSelected: (_) => setState(() => _showActiveOnly = true),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertCard(FarmAlert alert) {
    final color = alert.color;
    return Opacity(
      opacity: alert.isAcknowledged ? 0.68 : 1.0,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: alert.isAcknowledged
                ? Colors.grey.shade200
                : color.withValues(alpha: 0.55),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: _navy.withValues(alpha: 0.12),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(alert.icon, color: color, size: 20),
                ),
                const SizedBox(width: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    alert.farmName,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  alert.timeAgo,
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              alert.title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: _navy,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              alert.description,
              style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (alert.isAcknowledged)
                  Row(
                    children: [
                      Icon(Icons.check_circle_rounded,
                          size: 16, color: Colors.green.shade600),
                      const SizedBox(width: 4),
                      Text(
                        'Acknowledged',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.green.shade700,
                        ),
                      ),
                    ],
                  )
                else
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _blue,
                      side: const BorderSide(color: _blue),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => _alertService.acknowledgeAlert(alert.id),
                    icon: const Icon(Icons.check_rounded, size: 16),
                    label: const Text(
                      'Acknowledge',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.notifications_off_outlined,
              size: 52, color: Colors.grey.shade400),
          const SizedBox(height: 10),
          Text(
            'All clear! No active alerts.',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }
}