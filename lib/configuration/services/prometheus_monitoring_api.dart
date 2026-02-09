import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;

import 'monitoring_api.dart';
import '../models/device.dart';
import '../models/alert.dart';
import '../models/anomaly.dart';
import '../models/time_series.dart';

class PrometheusMonitoringApi implements MonitoringApi {
  static const String baseUrl = "http://10.0.2.2:9090";

  final http.Client _client;

  PrometheusMonitoringApi({http.Client? client})
      : _client = client ?? http.Client();

  /// =========================
  /// BASIC QUERY (instant)
  /// =========================
  Future<List<dynamic>> _query(String promQuery) async {
    final uri = Uri.parse('$baseUrl/api/v1/query')
        .replace(queryParameters: {'query': promQuery});

    final response =
        await _client.get(uri).timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception(
          "Prometheus HTTP error ${response.statusCode}: ${response.body}");
    }

    final Map<String, dynamic> decoded = json.decode(response.body);

    if (decoded['status'] != 'success') {
      throw Exception("Prometheus query failed: ${decoded['status']}");
    }

    return decoded['data']?['result'] as List<dynamic>? ?? [];
  }

  /// =========================
  /// RANGE QUERY (for charts)
  /// =========================
  Future<List<dynamic>> _queryRange(
    String promQuery, {
    required Duration interval,
  }) async {
    final end = DateTime.now().toUtc();
    final start = end.subtract(interval);

    final uri = Uri.parse('$baseUrl/api/v1/query_range').replace(
      queryParameters: {
        'query': promQuery,
        'start': (start.millisecondsSinceEpoch / 1000).toString(),
        'end': (end.millisecondsSinceEpoch / 1000).toString(),
        'step': '15',
      },
    );

    final response =
        await _client.get(uri).timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception(
          "Prometheus HTTP error ${response.statusCode}: ${response.body}");
    }

    final Map<String, dynamic> decoded = json.decode(response.body);

    if (decoded['status'] != 'success') {
      throw Exception("Prometheus range query failed");
    }

    return decoded['data']?['result'] as List<dynamic>? ?? [];
  }

  /// =========================
  /// FETCH DEVICES
  /// =========================
  @override
  Future<List<Device>> fetchDevices() async {
    final results = await _query('up');

    return results.map<Device>((item) {
      final metric = item['metric'] as Map<String, dynamic>? ?? {};
      final value = item['value'] as List<dynamic>? ?? const [];

      final instance = metric['instance']?.toString() ?? 'unknown';
      final isUp = value.length > 1 && value[1].toString().trim() == "1";

      return Device(
        id: instance,
        name: instance,
        ipAddress: instance,
        status: isUp ? DeviceStatus.up : DeviceStatus.down,
        type: DeviceType.server,
      );
    }).toList();
  }

  /// =========================
  /// FETCH ALERTS
  /// =========================
  @override
  Future<List<Alert>> fetchAlerts() async {
    final results = await _query('ALERTS{alertstate="firing"}');

    return results.map<Alert>((item) {
      final metric = item['metric'] as Map<String, dynamic>? ?? {};
      final value = item['value'] as List<dynamic>? ?? const [];

      return Alert(
        id: metric['alertname'] ?? 'unknown',
        message: metric['alertname'] ?? 'Unknown Alert',
        severity: metric['severity'] ?? 'warning',
        timestamp: value.isNotEmpty
            ? DateTime.fromMillisecondsSinceEpoch(
                (double.parse(value[0].toString()) * 1000).toInt(),
                isUtc: true,
              )
            : DateTime.now().toUtc(),
        status: metric['alertstate'] ?? 'unknown',
        metric: metric['__name__'] ?? 'unknown',
        deviceName: metric['instance'] ?? 'unknown',
      );
    }).toList();
  }

  /// =========================
  /// FETCH METRIC SERIES
  /// =========================
  @override
  Future<List<MetricSeries>> fetchDeviceSeries(
    String deviceId, {
    required Duration interval,
  }) async {
    final query =
        'rate(node_cpu_seconds_total{instance="$deviceId",mode!="idle"}[5m])';

    final results = await _queryRange(query, interval: interval);

    return results.map<MetricSeries>((item) {
      final metric = item['metric'] as Map<String, dynamic>? ?? {};
      final values = item['values'] as List<dynamic>? ?? [];

      final points = values.map<TimeSeriesPoint>((v) {
        final timestamp = double.parse(v[0].toString());
        final value = double.parse(v[1].toString());

        return TimeSeriesPoint(
          timestamp: DateTime.fromMillisecondsSinceEpoch(
            (timestamp * 1000).toInt(),
            isUtc: true,
          ),
          value: value,
        );
      }).toList();

      return MetricSeries(
        metric: metric['instance'] ?? deviceId,
        points: points,
      );
    }).toList();
  }

  /// =========================
  /// FETCH ANOMALIES
  /// =========================
  @override
  Future<List<Anomaly>> fetchAnomalies() async {
    // Belum ada logic anomaly detection
    return [];
  }

  void dispose() {
    _client.close();
  }
}
