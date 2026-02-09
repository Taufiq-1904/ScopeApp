import 'dart:async';

import 'package:flutter/material.dart';
import '../models/device.dart';
import '../models/time_series.dart';
import '../services/mock_monitoring_api.dart';
import '../services/monitoring_api.dart';
import '../services/refresh_settings.dart';
import '../widgets/metric_line_chart.dart';

class DeviceDetailScreen extends StatefulWidget {
  final Device device;

  const DeviceDetailScreen({Key? key, required this.device}) : super(key: key);

  @override
  State<DeviceDetailScreen> createState() => _DeviceDetailScreenState();
}

class _DeviceDetailScreenState extends State<DeviceDetailScreen> {
  final MonitoringApi _api = MockMonitoringApi();
  final RefreshSettings _refreshSettings = RefreshSettings.instance;

  Map<String, List<TimeSeriesPoint>> _series = {};
  bool _loadingSeries = true;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadSeries();
    _refreshSettings.refreshIntervalSeconds.addListener(_resetAutoRefresh);
    _resetAutoRefresh();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _refreshSettings.refreshIntervalSeconds.removeListener(_resetAutoRefresh);
    super.dispose();
  }

  Future<void> _loadSeries() async {
    final series = await _api.fetchDeviceSeries(
      widget.device.id,
      interval: const Duration(seconds: 30),
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _series = {
        for (final metric in series) metric.metric: _downsample(metric.points),
      };
      _loadingSeries = false;
    });
  }

  void _resetAutoRefresh() {
    _refreshTimer?.cancel();
    final seconds = _refreshSettings.refreshIntervalSeconds.value;
    _refreshTimer = Timer.periodic(Duration(seconds: seconds), (_) {
      _loadSeries();
    });
  }

  @override
  Widget build(BuildContext context) {
    final metrics = widget.device.metrics;
    final isUp = widget.device.status == DeviceStatus.up;
    final statusColor = isUp ? Colors.green : Colors.red;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.device.name),
        actions: [_buildIntervalMenu()],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            // ignore: deprecated_member_use
                            color: statusColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: statusColor, width: 1.2),
                          ),
                          child: Text(
                            isUp ? 'UP' : 'DOWN',
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          _getDeviceIcon(widget.device.type),
                          color: _getDeviceColor(widget.device.type),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      widget.device.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.device.ipAddress,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[700],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _getDeviceTypeName(widget.device.type),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Device Metrics',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 8),
            _buildMetricCard(
              label: 'CPU Usage (%)',
              value: _formatPercent(metrics?.cpuUsage),
              icon: Icons.speed,
              color: Colors.blue,
            ),
            _buildMetricCard(
              label: 'Memory Usage (%)',
              value: _formatPercent(metrics?.memoryUsage),
              icon: Icons.memory,
              color: Colors.teal,
            ),
            _buildMetricCard(
              label: 'Disk Usage (%)',
              value: _formatPercent(metrics?.diskUsage),
              icon: Icons.storage,
              color: Colors.orange,
            ),
            _buildMetricCard(
              label: 'Network RX',
              value: _formatRate(metrics?.networkRxMbps),
              icon: Icons.download,
              color: Colors.indigo,
            ),
            _buildMetricCard(
              label: 'Network TX',
              value: _formatRate(metrics?.networkTxMbps),
              icon: Icons.upload,
              color: Colors.purple,
            ),
            _buildMetricCard(
              label: 'Latency',
              value: _formatLatency(metrics?.latencyMs),
              icon: Icons.network_ping,
              color: _statusColorForLatency(metrics?.latencyMs),
            ),
            _buildMetricCard(
              label: 'Packet Loss',
              value: _formatLoss(metrics?.packetLossPercent),
              icon: Icons.signal_wifi_connected_no_internet_4,
              color: _statusColorForLoss(metrics?.packetLossPercent),
            ),
            _buildMetricCard(
              label: 'Uptime',
              value: _formatUptime(metrics?.uptime),
              icon: Icons.timer,
              color: Colors.green,
            ),
            const SizedBox(height: 20),
            Text(
              'History (24 hours)',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 12),
            _buildChartSection('CPU', Colors.blue, '%'),
            _buildChartSection('Memory', Colors.teal, '%'),
            _buildChartSection('Disk', Colors.orange, '%'),
            _buildChartSection('Network RX', Colors.indigo, 'Mbps'),
            _buildChartSection('Network TX', Colors.purple, 'Mbps'),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                // ignore: deprecated_member_use
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                size: 20,
                color: color,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatPercent(double? value) {
    if (value == null) {
      return 'N/A';
    }
    return '${value.toStringAsFixed(1)}%';
  }

  String _formatRate(double? value) {
    if (value == null) {
      return 'N/A';
    }
    return '${value.toStringAsFixed(1)} Mbps';
  }

  String _formatLatency(double? value) {
    if (value == null) {
      return 'N/A';
    }
    return '${value.toStringAsFixed(0)} ms';
  }

  String _formatLoss(double? value) {
    if (value == null) {
      return 'N/A';
    }
    return '${value.toStringAsFixed(1)}%';
  }

  String _formatUptime(Duration? uptime) {
    if (uptime == null) {
      return 'N/A';
    }
    if (uptime.inSeconds == 0) {
      return '0m';
    }

    final days = uptime.inDays;
    final hours = uptime.inHours.remainder(24);
    final minutes = uptime.inMinutes.remainder(60);
    final parts = <String>[];

    if (days > 0) {
      parts.add('${days}d');
    }
    if (hours > 0) {
      parts.add('${hours}h');
    }
    if (minutes > 0) {
      parts.add('${minutes}m');
    }

    return parts.join(' ');
  }

  Widget _buildChartSection(String metric, Color color, String unit) {
    final points = _series[metric] ?? [];
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              metric,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            _loadingSeries
                ? const SizedBox(
                    height: 160,
                    child: Center(child: CircularProgressIndicator()),
                  )
                : MetricLineChart(points: points, color: color, unit: unit),
          ],
        ),
      ),
    );
  }

  List<TimeSeriesPoint> _downsample(List<TimeSeriesPoint> points) {
    if (points.length <= 240) {
      return points;
    }
    final step = (points.length / 240).ceil();
    final sampled = <TimeSeriesPoint>[];
    for (var index = 0; index < points.length; index += step) {
      sampled.add(points[index]);
    }
    return sampled;
  }

  Color _statusColorForLatency(double? latency) {
    if (latency == null) {
      return Colors.grey;
    }
    if (latency >= 200) {
      return Colors.red;
    }
    if (latency >= 100) {
      return Colors.orange;
    }
    return Colors.green;
  }

  Color _statusColorForLoss(double? loss) {
    if (loss == null) {
      return Colors.grey;
    }
    if (loss >= 5) {
      return Colors.red;
    }
    if (loss >= 1) {
      return Colors.orange;
    }
    return Colors.green;
  }

  IconData _getDeviceIcon(DeviceType type) {
    switch (type) {
      case DeviceType.server:
        return Icons.dns;
      case DeviceType.router:
        return Icons.router;
      case DeviceType.switchDevice:
        return Icons.hub;
    }
  }

  Color _getDeviceColor(DeviceType type) {
    switch (type) {
      case DeviceType.server:
        return Colors.blue;
      case DeviceType.router:
        return Colors.orange;
      case DeviceType.switchDevice:
        return Colors.purple;
    }
  }

  String _getDeviceTypeName(DeviceType type) {
    switch (type) {
      case DeviceType.server:
        return 'Server';
      case DeviceType.router:
        return 'Router';
      case DeviceType.switchDevice:
        return 'Switch';
    }
  }

  Widget _buildIntervalMenu() {
    return PopupMenuButton<int>(
      icon: const Icon(Icons.timer_outlined),
      tooltip: 'Auto refresh interval',
      onSelected: (value) {
        _refreshSettings.setIntervalSeconds(value);
      },
      itemBuilder: (context) => const [
        PopupMenuItem(value: 5, child: Text('5 seconds')),
        PopupMenuItem(value: 10, child: Text('10 seconds')),
        PopupMenuItem(value: 30, child: Text('30 seconds')),
      ],
    );
  }
}
