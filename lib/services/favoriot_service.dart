import 'dart:convert';
import 'dart:io';
import 'package:http/io_client.dart';
import '../models/farm.dart';

class FarmHistoryData {
  final Map<String, List<double>> series;
  final List<String> labels;

  const FarmHistoryData({required this.series, required this.labels});
}

class FavoriotService {
  static const String _baseUrl = 'https://apiv2.favoriot.com/v2/streams';
  final String apiKey;

  FavoriotService({required this.apiKey});

  IOClient _createClient() {
    final ioClient = HttpClient()
      ..badCertificateCallback =
          (X509Certificate cert, String host, int port) => true;
    return IOClient(ioClient);
  }

  Future<List> _fetchStreams(
    String deviceId, {
    int max = 1,
  }) async {
    final uri = Uri.parse('$_baseUrl?device_developer_id=$deviceId&max=$max');
    final client = _createClient();

    try {
      final response = await client.get(
        uri,
        headers: {
          'apikey': apiKey,
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final List<dynamic> results = decoded['results'] ?? [];
        return results.map((e) => Map<String, dynamic>.from(e)).toList();
      }
      throw Exception('Failed to load $deviceId (${response.statusCode})');
    } finally {
      client.close();
    }
  }

  Future<List<Farm>> fetchAllFarms() async {
    final streams = await Future.wait([
      _fetchStreams('IHAB@ioteamskict', max: 1),
      _fetchStreams('NIHAB@ioteamskict', max: 1),
    ]);

    if (streams[0].isEmpty || streams[1].isEmpty) {
      throw Exception('No stream data returned from Favoriot');
    }

    final farmA = Farm.fromCombinedDevices(
      farmName: 'Farm A',
      ihabStreamJson: streams[0].first,
      nihabStreamJson: streams[1].first,
    );

    return [
      farmA,
      sampleFarms[1], // Farm B (sample)
      sampleFarms[2], // Farm C (sample)
    ];
  }

  /// Fetches the last [max] historical streams for the detail chart.
  /// Returns null for sample farms (Farm B / Farm C) so they keep fallback data.
  Future<FarmHistoryData?> fetchFarmHistory(
    String farmName, {
    int max = 7,
  }) async {
    if (farmName != 'Farm A') return null;

    final streams = await Future.wait([
      _fetchStreams('IHAB@ioteamskict', max: max),
      _fetchStreams('NIHAB@ioteamskict', max: max),
    ]);

    // Favoriot returns newest first; reverse so chart reads oldest -> newest
    final ihabList = streams[0].reversed.toList();
    final nihabList = streams[1].reversed.toList();

    final count =
        ihabList.length < nihabList.length ? ihabList.length : nihabList.length;
    if (count == 0) return null;

    const months = [
      'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
      'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC',
    ];

    double? parseNum(dynamic val) =>
        val == null ? null : double.tryParse(val.toString());

    String formatTimestamp(dynamic raw) {
      final dt = DateTime.tryParse(raw?.toString() ?? '')?.toLocal();
      if (dt == null) return '--';
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      return '${dt.day} ${months[dt.month - 1]}\n$hh:$mm';
    }

    final series = <String, List<double>>{
      'Dissolved Oxygen': [],
      'pH Level': [],
      'Turbidity': [],
      'Water Temp': [],
      'Ambient Temp': [],
      'Humidity': [],
    };
    final labels = <String>[];

    for (int i = 0; i < count; i++) {
      final ihabData = Map<String, dynamic>.from(ihabList[i]['data'] ?? {});
      final nihabData = Map<String, dynamic>.from(nihabList[i]['data'] ?? {});

      series['Dissolved Oxygen']!.add(parseNum(ihabData['DO']) ?? 0);
      series['pH Level']!.add(parseNum(ihabData['water_pH']) ?? 0);
      series['Turbidity']!.add(parseNum(nihabData['turbidity']) ?? 0);
      series['Water Temp']!.add(
        parseNum(nihabData['water_temp'] ?? ihabData['water_Temp']) ?? 0,
      );
      series['Ambient Temp']!.add(
        parseNum(nihabData['temperature'] ?? ihabData['ambient_Temperature']) ?? 0,
      );
      series['Humidity']!.add(
        parseNum(nihabData['humidity'] ?? ihabData['ambient_Humidity']) ?? 0,
      );

      labels.add(formatTimestamp(ihabList[i]['stream_created_at']));
    }

    return FarmHistoryData(series: series, labels: labels);
  }
}