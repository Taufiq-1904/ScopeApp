import 'dart:math';

import '../data/mock_data.dart';
import '../models/alert.dart';
import '../models/anomaly.dart';
import '../models/device.dart';
import '../models/time_series.dart';
import 'monitoring_api.dart';

class MockMonitoringApi implements MonitoringApi {
  final Random _random = Random();

  @override
  Future<List<Device>> fetchDevices() async {
    return MockData.getDevices();
  }

  @override
  Future<List<Alert>> fetchAlerts() async {
    final devices = MockData.getDevices();
    final alerts = <Alert>[];

    for (final device in devices) {
      if (device.metrics == null) {
        continue;
      }

      alerts.addAll(_buildAlertsForDevice(device));
    }

    alerts.addAll(MockData.getHistoricalAlerts());
    alerts.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return alerts;
  }

  @override
  Future<List<MetricSeries>> fetchDeviceSeries(
    String deviceId, {
    required Duration interval,
  }) async {
    final now = DateTime.now();
    final start = now.subtract(const Duration(hours: 24));
    final points = _generatePoints(start, now, interval);

    return [
      MetricSeries(metric: 'CPU', points: _mapPoints(points, 55, 20)),
      MetricSeries(metric: 'Memory', points: _mapPoints(points, 62, 18)),
      MetricSeries(metric: 'Disk', points: _mapPoints(points, 70, 12)),
      MetricSeries(metric: 'Network RX', points: _mapPoints(points, 220, 60)),
      MetricSeries(metric: 'Network TX', points: _mapPoints(points, 180, 50)),
    ];
  }

  @override
  Future<List<Anomaly>> fetchAnomalies() async {
    final devices = MockData.getDevices();
    final now = DateTime.now();
    final anomalies = <Anomaly>[];

    for (final device in devices) {
      final metrics = device.metrics;
      if (metrics == null) {
        continue;
      }

      final currentBandwidth = metrics.networkRxMbps + metrics.networkTxMbps;
      final baseline = currentBandwidth / (1.4 + _random.nextDouble() * 0.4);

      if (currentBandwidth > baseline * 1.4) {
        anomalies.add(
          Anomaly(
            id: 'anomaly-${device.id}',
            deviceId: device.id,
            deviceName: device.name,
            metric: 'Bandwidth',
            value: currentBandwidth,
            baseline: baseline,
            timestamp: now,
            severity: AnomalySeverity.warning,
            status: AnomalyStatus.ongoing,
          ),
        );
      }
    }

    if (devices.isNotEmpty) {
      final device = devices.first;
      final metrics = device.metrics;
      if (metrics != null) {
        anomalies.add(
          Anomaly(
            id: 'anomaly-${device.id}-resolved',
            deviceId: device.id,
            deviceName: device.name,
            metric: 'Bandwidth',
            value: metrics.networkRxMbps + metrics.networkTxMbps + 40,
            baseline: (metrics.networkRxMbps + metrics.networkTxMbps) * 0.6,
            timestamp: now.subtract(const Duration(hours: 6)),
            severity: AnomalySeverity.warning,
            status: AnomalyStatus.resolved,
            resolvedAt: now.subtract(const Duration(hours: 4)),
          ),
        );
      }
    }

    return anomalies;
  }

  List<Alert> _buildAlertsForDevice(Device device) {
    final metrics = device.metrics!;
    final alerts = <Alert>[];
    final now = DateTime.now();

    if (device.status == DeviceStatus.down) {
      alerts.add(
        Alert(
          id: 'alert-${device.id}-down',
          severity: AlertSeverity.critical,
          status: AlertStatus.ongoing,
          metric: 'Ping',
          message: 'Ping timeout - device unreachable',
          deviceName: device.name,
          timestamp: now.subtract(const Duration(minutes: 4)),
        ),
      );
    }

    if (metrics.cpuUsage > 85) {
      alerts.add(
        Alert(
          id: 'alert-${device.id}-cpu',
          severity: AlertSeverity.warning,
          status: AlertStatus.ongoing,
          metric: 'CPU',
          message: 'CPU usage above 85% (${metrics.cpuUsage.toStringAsFixed(1)}%)',
          deviceName: device.name,
          timestamp: now.subtract(const Duration(minutes: 6)),
        ),
      );
    }

    if (metrics.memoryUsage > 90) {
      alerts.add(
        Alert(
          id: 'alert-${device.id}-mem',
          severity: AlertSeverity.warning,
          status: AlertStatus.ongoing,
          metric: 'Memory',
          message:
              'Memory usage above 90% (${metrics.memoryUsage.toStringAsFixed(1)}%)',
          deviceName: device.name,
          timestamp: now.subtract(const Duration(minutes: 8)),
        ),
      );
    }

    if (metrics.diskUsage > 90) {
      alerts.add(
        Alert(
          id: 'alert-${device.id}-disk',
          severity: AlertSeverity.critical,
          status: AlertStatus.ongoing,
          metric: 'Disk',
          message: 'Disk usage above 90% (${metrics.diskUsage.toStringAsFixed(1)}%)',
          deviceName: device.name,
          timestamp: now.subtract(const Duration(minutes: 10)),
        ),
      );
    }

    return alerts;
  }

  List<DateTime> _generatePoints(
    DateTime start,
    DateTime end,
    Duration interval,
  ) {
    final points = <DateTime>[];
    var cursor = start;
    while (cursor.isBefore(end)) {
      points.add(cursor);
      cursor = cursor.add(interval);
    }
    return points;
  }

  List<TimeSeriesPoint> _mapPoints(
    List<DateTime> timestamps,
    double base,
    double variance,
  ) {
    final points = <TimeSeriesPoint>[];
    for (final time in timestamps) {
      final jitter = (_random.nextDouble() * 2 - 1) * variance;
      points.add(
        TimeSeriesPoint(
          timestamp: time,
          value: (base + jitter).clamp(0, 1000),
        ),
      );
    }

    return points;
  }
}
