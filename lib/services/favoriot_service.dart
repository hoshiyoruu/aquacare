import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/farm.dart';

class FavoriotService {
  static const String _baseUrl = 'https://apiv2.favoriot.com/v2/streams';
  final String apiKey;

  FavoriotService({required this.apiKey});

  Future _fetchLatestStream(String deviceId) async {
    final uri = Uri.parse('$_baseUrl?device_developer_id=$deviceId&max=1');

    final response = await http.get(
      uri,
      headers: {
        'apikey': apiKey,
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      final List<dynamic> results = decoded['results'] ?? [];
      if (results.isNotEmpty) {
        return Map<String, dynamic>.from(results.first);
      }
    }
    throw Exception('Failed to load $deviceId (${response.statusCode})');
  }

  Future<List<Farm>> fetchAllFarms() async {
    // Fetch both IHAB and NIHAB streams at the same time
    final streams = await Future.wait([
      _fetchLatestStream('IHAB@ioteamskict'),
      _fetchLatestStream('NIHAB@ioteamskict'),
    ]);

    final farmA = Farm.fromCombinedDevices(
      farmName: 'Farm A',
      ihabStreamJson: streams[0],
      nihabStreamJson: streams[1],
    );

    return [
      farmA,
      sampleFarms[1], // Farm B (sample)
      sampleFarms[2], // Farm C (sample)
    ];
  }
}