import 'dart:math';
import 'package:flutter/material.dart';
import '../models/farm.dart';
import '../services/favoriot_service.dart';
import '../services/pdf_report_service.dart';
import '../widgets/water_background.dart';

/// Farm details: status banner, live parameters (the 6 metrics from farm.dart),
/// and a single combined grouped bar chart laid out like the Favoriot dashboard.
class FarmDetailsScreen extends StatefulWidget {
  final Farm farm;

  const FarmDetailsScreen({super.key, required this.farm});

  @override
  State<FarmDetailsScreen> createState() => _FarmDetailsScreenState();
}

class _FarmDetailsScreenState extends State<FarmDetailsScreen> {
  static const Color _blue = Color(0xFF1F4FD8);
  static const Color _navy = Color(0xFF0F2A7A);
  static const List<String> _months = [
    'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
    'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC',
  ];

  // Replace with your Favoriot Read-Only API Key
  final FavoriotService _favoriotService = FavoriotService(
    apiKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VybmFtZSI6ImlvdGVhbXNraWN0IiwicmVhZF93cml0ZSI6ZmFsc2UsImlhdCI6MTc5NjkwOTg2Nn0.LsT9BnC7xsILkUjbht_yO_Ny8e7sNrM4Wjmb9URMwaU',
  );

  late Map<String, List<double>> _history = _loadSampleHistory();
  late List<String> _dayLabels = _buildSampleLabels();
  bool _isLoadingHistory = true;
  bool _isLiveHistory = false;

  /// Tracks which series are currently toggled OFF in the chart legend.
  final Set<String> _hiddenSeries = {};
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _fetchLiveHistory();
  }

  Future<void> _fetchLiveHistory() async {
    try {
      final live = await _favoriotService.fetchFarmHistory(
        widget.farm.name,
        max: 7,
      );
      if (!mounted) return;
      setState(() {
        if (live != null) {
          _history = live.series;
          _dayLabels = live.labels;
          _isLiveHistory = true;
        }
        _isLoadingHistory = false;
      });
    } catch (e) {
      debugPrint('Favoriot history fetch error: $e');
      if (mounted) {
        setState(() => _isLoadingHistory = false);
      }
    }
  }

  /// Fallback sample history used while loading or for non-live farms.
  Map<String, List<double>> _loadSampleHistory() {
    final seed = widget.farm.name.codeUnits.fold<int>(0, (a, b) => a + b);
    final rng = Random(seed);
    final result = <String, List<double>>{};

    for (final metric in widget.farm.metrics) {
      final current = metric.value;
      if (current == null) continue;
      result[metric.title] = [
        for (var i = 0; i < 6; i++) current * (0.85 + rng.nextDouble() * 0.30),
        current,
      ];
    }
    return result;
  }

  List<String> _buildSampleLabels() {
    final now = DateTime.now();
    return [
      for (int i = 6; i >= 0; i--)
        () {
          final d = now.subtract(Duration(days: i));
          return '${d.day} ${_months[d.month - 1]}';
        }(),
    ];
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: _navy.withValues(alpha: 0.22),
          blurRadius: 16,
          spreadRadius: 1,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }

  Future<void> _exportPdf() async {
    if (_exporting) return;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Export ${widget.farm.name} Report',
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold, color: _navy),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.picture_as_pdf_rounded, color: _blue),
                title: const Text('Download PDF Report'),
                subtitle:
                    const Text('Includes sensor readings, algal risk & AI plan'),
                onTap: () async {
                  Navigator.pop(ctx);
                  setState(() => _exporting = true);
                  try {
                    await PdfReportService.exportFarmReport(widget.farm);
                  } finally {
                    if (mounted) setState(() => _exporting = false);
                  }
                },
              ),
              ListTile(
                leading:
                    const Icon(Icons.table_chart_rounded, color: Colors.green),
                title: const Text('Export Raw CSV'),
                subtitle: const Text('Spreadsheet-ready telemetry log'),
                onTap: () async {
                  Navigator.pop(ctx);
                  setState(() => _exporting = true);
                  try {
                    await PdfReportService.exportFarmCsv(widget.farm);
                  } finally {
                    if (mounted) setState(() => _exporting = false);
                  }
                },
              ),
            ],
          ),
        ),
      ),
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
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
                    child: _buildHeader(),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      children: [
                        _buildStatusBanner(),
                        const SizedBox(height: 22),
                        _sectionTitle('Live Parameters'),
                        const SizedBox(height: 12),
                        _buildParameters(),
                        const SizedBox(height: 24),
                        _buildCombinedMonitoringCard(),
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

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: _navy,
      ),
    );
  }

  // ---------------------------------------------------------------- header

  Widget _buildHeader() {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              size: 22, color: _navy),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            widget.farm.name,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: _navy,
            ),
          ),
        ),
        if (_exporting)
          const Padding(
            padding: EdgeInsets.all(12),
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          )
        else
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined,
                size: 28, color: _navy),
            tooltip: 'Export report (PDF)',
            onPressed: _exportPdf,
          ),
      ],
    );
  }

  // ---------------------------------------------------------------- banner

  Widget _buildStatusBanner() {
    final status = widget.farm.status;
    final color = status.color;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          Icon(status.icon, color: color, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  status.label.toUpperCase(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.farm.statusMessage,
                  style: const TextStyle(fontSize: 13, color: _navy),
                ),
                const SizedBox(height: 4),
                Text(
                  'Last updated just now',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ parameters

  /// 6 parameters from farm.dart in a 2-column x 3-row grid.
  Widget _buildParameters() {
    final metrics = widget.farm.metrics;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          for (int i = 0; i < metrics.length; i += 2) ...[
            Row(
              children: [
                Expanded(child: _sensorTile(metrics[i])),
                const SizedBox(width: 10),
                Expanded(
                  child: i + 1 < metrics.length
                      ? _sensorTile(metrics[i + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
            if (i + 2 < metrics.length) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _sensorTile(SensorMetric metric) {
    final Color sensorColor = metric.displayColor;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.darkNavy.withValues(alpha: 0.10),
            blurRadius: 10,
            spreadRadius: 0,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(metric.icon, color: sensorColor, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  metric.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _navy,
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
                  color: sensorColor,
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

  // ----------------------------------------- combined water quality chart

  List<_BarSeries> _buildAllSeries() {
    return [
      for (final metric in widget.farm.metrics)
        if (_history.containsKey(metric.title))
          _BarSeries(metric.title, metric.color, _history[metric.title]!),
    ];
  }

  Widget _buildCombinedMonitoringCard() {
    final allSeries = _buildAllSeries();
    final visibleSeries =
        allSeries.where((s) => !_hiddenSeries.contains(s.name)).toList();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Water Quality Monitoring',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF445B82),
                ),
              ),
              if (_isLiveHistory) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'LIVE',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          if (_isLoadingHistory)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 60),
              child: CircularProgressIndicator(),
            )
          else if (allSeries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Text(
                'No sensor history available yet',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            )
          else ...[
            // Horizontally scrollable so all 6 bars per timestamp have ample width
            LayoutBuilder(
              builder: (context, constraints) {
                final chartWidth =
                    max(constraints.maxWidth, _dayLabels.length * 86.0);

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: chartWidth,
                    height: 260,
                    child: CustomPaint(
                      painter: _BarChartPainter(
                        series: visibleSeries,
                        labels: _dayLabels,
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            // Interactive Favoriot-style legend matching each metric's color
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 14,
              runSpacing: 8,
              children: [
                for (final s in allSeries) _legendItem(s, allSeries.length),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Tap a parameter in the legend to show/hide it',
              style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
            ),
          ],
        ],
      ),
    );
  }

  Widget _legendItem(_BarSeries s, int totalCount) {
    final isHidden = _hiddenSeries.contains(s.name);
    return InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: () {
        setState(() {
          if (isHidden) {
            _hiddenSeries.remove(s.name);
          } else if (_hiddenSeries.length < totalCount - 1) {
            _hiddenSeries.add(s.name);
          }
        });
      },
      child: Opacity(
        opacity: isHidden ? 0.35 : 1.0,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 14,
              height: 10,
              decoration: BoxDecoration(
                color: s.color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              s.name,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade700,
                decoration: isHidden ? TextDecoration.lineThrough : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarSeries {
  final String name;
  final Color color;
  final List<double> values;

  const _BarSeries(this.name, this.color, this.values);
}

/// Grouped bar chart styled after the Favoriot dashboard.
class _BarChartPainter extends CustomPainter {
  final List<_BarSeries> series;
  final List<String> labels;

  _BarChartPainter({
    required this.series,
    required this.labels,
  });

  double _niceStep(double raw) {
    if (raw <= 0) return 1;
    final exp = pow(10, (log(raw) / ln10).floor()).toDouble();
    final f = raw / exp;
    final nf = f <= 1 ? 1 : (f <= 2 ? 2 : (f <= 5 ? 5 : 10));
    return nf * exp;
  }

  String _axisLabel(double v, double step) {
    if (step >= 1000) {
      final intVal = v.round();
      return intVal.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},');
    }
    if (step >= 1) return v.toStringAsFixed(0);
    return v.toStringAsFixed(step >= 0.1 ? 1 : 2);
  }

  TextPainter _text(String text, double fontSize, Color color,
      {FontWeight weight = FontWeight.normal}) {
    return TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontSize: fontSize, color: color, fontWeight: weight),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final n = labels.length;

    double maxV = 0;
    for (final s in series) {
      for (final v in s.values) {
        if (v > maxV) maxV = v;
      }
    }
    if (maxV <= 0) maxV = 1;
    final step = _niceStep(maxV / 5);
    final ticks = (maxV / step).ceil();
    final top = step * ticks;

    final tickPainters = [
      for (var i = 0; i <= ticks; i++)
        _text(_axisLabel(step * i, step), 9.5, const Color(0xFF4A4A5A)),
    ];
    final widest = tickPainters.map((t) => t.width).reduce(max);

    final valueHeader = _text('Value', 9, Colors.grey.shade400);
    final timeFooter = _text('Time', 9, Colors.grey.shade400);

    final left = max(widest + 10, valueHeader.width + 6);
    final right = timeFooter.width + 12;
    const topMargin = 18.0;
    const bottom = 32.0;

    final plot = Rect.fromLTRB(
        left, topMargin, size.width - right, size.height - bottom);

    // "Value" at top-left and "Time" at bottom-right
    valueHeader.paint(canvas, Offset(plot.left - valueHeader.width / 2, 2));
    timeFooter.paint(
        canvas, Offset(plot.right + 6, plot.bottom - timeFooter.height / 2));

    final gridPaint = Paint()
      ..color = Colors.grey.withValues(alpha: 0.18)
      ..strokeWidth = 1;
    final axisPaint = Paint()
      ..color = Colors.grey.withValues(alpha: 0.35)
      ..strokeWidth = 1;

    // Horizontal grid lines and Y labels
    for (var i = 0; i <= ticks; i++) {
      final y = plot.bottom - plot.height * i / ticks;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);
      final tp = tickPainters[i];
      tp.paint(canvas, Offset(plot.left - 6 - tp.width, y - tp.height / 2));
    }

    // Vertical column dividers (like Favoriot grid)
    final groupW = plot.width / n;
    for (var i = 0; i <= n; i++) {
      final x = plot.left + groupW * i;
      canvas.drawLine(Offset(x, plot.top), Offset(x, plot.bottom), gridPaint);
    }

    // Bottom X axis line
    canvas.drawLine(plot.bottomLeft, plot.bottomRight, axisPaint);

    // Grouped bars & X labels
    final count = series.length;
    if (count == 0) return;

    const gap = 2.0;
    final barW = ((groupW * 0.76 - gap * (count - 1)) / count)
        .clamp(4.0, 16.0)
        .toDouble();
    final totalW = barW * count + gap * (count - 1);

    for (var i = 0; i < n; i++) {
      final cx = plot.left + groupW * i + groupW / 2;

      for (var k = 0; k < count; k++) {
        final s = series[k];
        if (i >= s.values.length) continue;
        final v = s.values[i];
        final h = plot.height * v / top;
        final x0 = cx - totalW / 2 + k * (barW + gap);
        final rect = Rect.fromLTWH(x0, plot.bottom - h, barW, h);

        canvas.drawRect(rect, Paint()..color = s.color);
      }

      final lp = _text(labels[i], 9.0, const Color(0xFF4A4A5A));
      final lx = (cx - lp.width / 2).clamp(0.0, size.width - lp.width);
      lp.paint(canvas, Offset(lx.toDouble(), plot.bottom + 5));
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter old) =>
      old.series != series || old.labels != labels;
}