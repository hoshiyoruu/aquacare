import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/farm.dart';
import '../services/favoriot_service.dart';
import 'farm_details_screen.dart';
import '../widgets/water_background.dart';

class HomeScreen extends StatefulWidget {
  final User user;

  const HomeScreen({super.key, required this.user});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Replace with your Favoriot Read-Only API Key
  final FavoriotService _favoriotService = FavoriotService(
    apiKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VybmFtZSI6ImlvdGVhbXNraWN0IiwicmVhZF93cml0ZSI6ZmFsc2UsImlhdCI6MTc5NjkwOTg2Nn0.LsT9BnC7xsILkUjbht_yO_Ny8e7sNrM4Wjmb9URMwaU',
  );

  List<Farm> _farms = sampleFarms;
  bool _isLive = false;
  bool _isSyncing = true;
  String? _errorMessage;
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    _fetchLiveFarms();
    // Automatically refresh every 15 seconds
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _fetchLiveFarms(),
    );
  }

  Future<void> _fetchLiveFarms() async {
    try {
      final liveFarms = await _favoriotService.fetchAllFarms();
      if (!mounted) return;
      setState(() {
        _farms = liveFarms;
        _isLive = true;
        _isSyncing = false;
        _errorMessage = null;
      });
    } catch (e) {
      debugPrint('Favoriot fetch error: $e');
      if (!mounted) return;
      setState(() {
        _isSyncing = false;
        _errorMessage = 'Offline — showing last/sample readings';
      });
    }
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  String get _firstName {
    final name = widget.user.displayName?.trim();
    if (name != null && name.isNotEmpty) return name.split(' ').first;
    return widget.user.email?.split('@').first ?? 'there';
  }

  List<Farm> get _alertFarms =>
      _farms.where((f) => f.status != FarmStatus.safe).toList();

  int _count(FarmStatus status) =>
      _farms.where((f) => f.status == status).length;

  /// Card style with a darker, more obvious shadow.
  /// Tweak alpha / blurRadius / offset below to adjust the shadow.
  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(25),
      boxShadow: [
        BoxShadow(
          color: AppColors.darkNavy.withValues(alpha: 0.22), // darkness
          blurRadius: 16, // softness
          spreadRadius: 1, // size
          offset: const Offset(0, 6), // how far it sits below the card
        ),
      ],
    );
  }

  void _openFarm(Farm farm) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => FarmDetailsScreen(farm: farm)),
    );
  }

  void _showNotifications() {
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            if (_alertFarms.isEmpty)
              const ListTile(title: Text('No alerts')),
            for (final farm in _alertFarms)
              ListTile(
                leading: Icon(farm.status.icon, color: farm.status.color),
                title: Text('${farm.name}: ${farm.status.label}'),
                subtitle: Text(farm.status.message),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _openFarm(farm);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String statusSubtitle = _isSyncing
        ? 'Syncing live data from Favoriot...'
        : (_errorMessage ??
            (_isLive
                ? 'Live data connected (Favoriot)'
                : 'Showing sample data (not live yet)'));

    return Scaffold(
      backgroundColor: AppColors.softBackground,
      body: WaterBackground(
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  // Fixed header: stays on screen while the content scrolls
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: _buildHeader(),
                  ),
                  // Scrollable content with pull-to-refresh
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _fetchLiveFarms,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                        children: [
                          Text(
                            'Welcome, $_firstName! 👋',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppColors.darkNavy,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            statusSubtitle,
                            style: TextStyle(
                              fontSize: 12,
                              color: _isLive
                                  ? Colors.green.shade700
                                  : Colors.grey.shade600,
                              fontWeight:
                                  _isLive ? FontWeight.w600 : FontWeight.normal,
                            ),
                          ),
                          const SizedBox(height: 20),
                          _sectionTitle('Overview'),
                          const SizedBox(height: 12),
                          _buildOverview(),
                          const SizedBox(height: 24),
                          _sectionTitle('Farms Overview'),
                          const SizedBox(height: 12),
                          for (final farm in _farms) ...[
                            _buildFarmCard(farm),
                            const SizedBox(height: 20),
                          ],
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

  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Color(0xFFE0F7FA),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.water_drop_rounded,
                  size: 24,
                  color: Color(0xFF0077B6),
                ),
              ),
              const SizedBox(width: 8),
              const Text.rich(
                TextSpan(
                  text: 'Aquacare',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                    color: Color(0xFF023E8A),
                  ),
                  children: [
                    TextSpan(
                      text: '+',
                      style: TextStyle(color: Color(0xFF0077B6)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: _showNotifications,
          tooltip: 'Notifications',
          icon: Badge(
            isLabelVisible: _alertFarms.isNotEmpty,
            label: Text('${_alertFarms.length}'),
            child: const Icon(Icons.notifications_none_rounded,
                size: 30, color: AppColors.darkNavy),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: AppColors.darkNavy,
      ),
    );
  }

  Widget _buildOverview() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _overviewCard('Total Farms', _farms.length,
                  Icons.set_meal_outlined, AppColors.primaryOcean),
            ),
            const SizedBox(width: 12),
            Expanded(child: _statusCard(FarmStatus.danger)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _statusCard(FarmStatus.caution)),
            const SizedBox(width: 12),
            Expanded(child: _statusCard(FarmStatus.safe)),
          ],
        ),
      ],
    );
  }

  Widget _statusCard(FarmStatus status) {
    return _overviewCard(
        status.label, _count(status), status.icon, status.color);
  }

  Widget _overviewCard(String label, int count, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          Icon(icon, color: color, size: 34),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600, color: color),
                ),
                Text(
                  '$count',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkNavy,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFarmCard(Farm farm) {
    final metrics = farm.metrics;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _sectionTitle(farm.name),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                decoration: BoxDecoration(
                  color: farm.status.color,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  farm.status.label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // 6 parameters: 2 columns x 3 rows
          for (int i = 0; i < metrics.length; i += 2) ...[
            Row(
              children: [
                Expanded(child: _sensorTile(metrics[i])),
                const SizedBox(width: 10),
                Expanded(child: _sensorTile(metrics[i + 1])),
              ],
            ),
            const SizedBox(height: 10),
          ],
          _buildAlertBanner(farm),
        ],
      ),
    );
  }

  Widget _sensorTile(SensorMetric metric) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(metric.icon, color: metric.color, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  metric.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.darkNavy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text.rich(
              TextSpan(
                text: metric.displayValue,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: metric.color,
                ),
                children: [
                  TextSpan(
                    text: ' ${metric.unit}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertBanner(Farm farm) {
    final color = farm.status.color;

    return Material(
      color: color.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: color.withValues(alpha: 0.4)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => _openFarm(farm),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              Icon(farm.status.icon, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  farm.status.message,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.darkNavy),
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: AppColors.darkNavy),
            ],
          ),
        ),
      ),
    );
  }
}