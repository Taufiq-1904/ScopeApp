import 'dart:convert';

import 'package:http/http.dart' as http;

class BackendMetricsApi {
  BackendMetricsApi({
    required this.baseUrl,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final api = BackendMetricsApi(baseUrl: 'http://10.0.2.2:4000');
  final http.Client _client;

  Future<double> fetchCpu() async {
    final data = await _getJson('/cpu');
    return _parseMetric(data, 'cpu');
  }

  Future<double> fetchMemory() async {
    final data = await _getJson('/memory');
    return _parseMetric(data, 'memory');
  }

  Future<double> fetchNetwork() async {
    final data = await _getJson('/network');
    return _parseMetric(data, 'network');
  }

  Future<Map<String, dynamic>> _getJson(String path) async {
    final uri = Uri.parse('$baseUrl$path');
    final response = await _client.get(uri);

    if (response.statusCode != 200) {
      throw Exception(
        'Backend request failed (${response.statusCode}): ${response.body}',
      );
    }

    final decoded = json.decode(response.body);

    if (decoded is! Map<String, dynamic>) {
      throw Exception('Unexpected response format for $path');
    }

    return decoded;
  }

  double _parseMetric(Map<String, dynamic> data, String key) {
    final rawValue = data[key];

    if (rawValue is num) {
      return rawValue.toDouble();
    }

    if (rawValue is String) {
      return double.tryParse(rawValue) ?? 0;
    }

    return 0;
  }

  void dispose() {
    _client.close();
  }
}
