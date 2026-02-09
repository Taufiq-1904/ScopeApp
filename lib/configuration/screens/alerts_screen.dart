// ignore_for_file: use_super_parameters

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:file_selector/file_selector.dart';
import '../models/alert.dart';
import '../models/anomaly.dart';
import '../models/device.dart';
import '../models/auth.dart';
import '../services/mock_monitoring_api.dart';
import '../services/monitoring_api.dart';
import '../services/refresh_settings.dart';
import '../services/report_service.dart';
import 'device_detail_screen.dart';

class AlertsScreen extends StatefulWidget {
  final UserRole role;

  const AlertsScreen({Key? key, required this.role}) : super(key: key);

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  final MonitoringApi _api = MockMonitoringApi();
  final ReportService _reportService = ReportService();
  final RefreshSettings _refreshSettings = RefreshSettings.instance;

  List<Alert> _alerts = [];
  List<Device> _devices = [];
  List<Anomaly> _anomalies = [];
  AlertStatus? _statusFilter;
  Timer? _refreshTimer;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
    _refreshSettings.refreshIntervalSeconds.addListener(_resetAutoRefresh);
    _resetAutoRefresh();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _refreshSettings.refreshIntervalSeconds.removeListener(_resetAutoRefresh);
    super.dispose();
  }

  Future<void> _loadData() async {
    final devices = await _api.fetchDevices();
    final alerts = await _api.fetchAlerts();
    final anomalies = await _api.fetchAnomalies();

    if (!mounted) {
      return;
    }

    setState(() {
      _devices = devices;
      _alerts = alerts;
      _anomalies = anomalies;
      _loading = false;
    });
  }

  void _resetAutoRefresh() {
    _refreshTimer?.cancel();
    final seconds = _refreshSettings.refreshIntervalSeconds.value;
    _refreshTimer = Timer.periodic(Duration(seconds: seconds), (_) {
      _loadData();
    });
  }

  List<Alert> get _filteredAlerts {
    if (_statusFilter == null) {
      return _alerts;
    }
    return _alerts.where((alert) => alert.status == _statusFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alerts'),
        actions: [
          _buildIntervalMenu(),
          IconButton(
            icon: const Icon(Icons.download_outlined),
            tooltip: 'Export report',
            onPressed: _exportReport,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _buildAlertList(),
      ),
    );
  }

  Widget _buildAlertList() {
    if (_filteredAlerts.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 120),
          Icon(
            Icons.check_circle_outline,
            size: 64,
            color: Colors.green[300],
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'No alerts',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8.0),
      itemCount: _filteredAlerts.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return _buildStatusFilter();
        }
        final alert = _filteredAlerts[index - 1];
        return _buildAlertCard(alert);
      },
    );
  }

  Widget _buildStatusFilter() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      child: Wrap(
        spacing: 8,
        children: [
          ChoiceChip(
            label: const Text('All'),
            selected: _statusFilter == null,
            onSelected: (_) {
              setState(() {
                _statusFilter = null;
              });
            },
          ),
          ChoiceChip(
            label: const Text('Ongoing'),
            selected: _statusFilter == AlertStatus.ongoing,
            onSelected: (_) {
              setState(() {
                _statusFilter = AlertStatus.ongoing;
              });
            },
          ),
          ChoiceChip(
            label: const Text('Resolved'),
            selected: _statusFilter == AlertStatus.resolved,
            onSelected: (_) {
              setState(() {
                _statusFilter = AlertStatus.resolved;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAlertCard(Alert alert) {
    final isCritical = alert.severity == AlertSeverity.critical;
    final levelColor = isCritical ? Colors.red : Colors.orange;
    final levelText = isCritical ? 'CRITICAL' : 'WARNING';
    final levelIcon = isCritical ? Icons.error : Icons.warning;
    final statusText =
        alert.status == AlertStatus.resolved ? 'RESOLVED' : 'ONGOING';
    final statusColor =
        alert.status == AlertStatus.resolved ? Colors.green : Colors.blueGrey;
    final canEdit = widget.role == UserRole.admin;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          Device? targetDevice;
          for (final device in _devices) {
            if (device.name == alert.deviceName) {
              targetDevice = device;
              break;
            }
          }

          if (targetDevice == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Device not found for this alert'),
              ),
            );
            return;
          }

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DeviceDetailScreen(device: targetDevice!),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      // ignore: deprecated_member_use
                      color: levelColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: levelColor, width: 1.5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          levelIcon,
                          size: 16,
                          color: levelColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          levelText,
                          style: TextStyle(
                            color: levelColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      // ignore: deprecated_member_use
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: statusColor, width: 1.2),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (canEdit)
                    PopupMenuButton<AlertStatus>(
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      tooltip: 'Update status',
                      onSelected: (value) {
                        _updateAlertStatus(alert, value);
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: AlertStatus.ongoing,
                          child: Text('Mark Ongoing'),
                        ),
                        PopupMenuItem(
                          value: AlertStatus.resolved,
                          child: Text('Mark Resolved'),
                        ),
                      ],
                    ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.access_time,
                    size: 16,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _formatTimestamp(alert.timestamp),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                alert.message,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Metric: ${alert.metric}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.devices,
                    size: 16,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 6),
                  Text(
                    alert.deviceName,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[700],
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: Colors.grey[400],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      final day = timestamp.day.toString().padLeft(2, '0');
      final month = timestamp.month.toString().padLeft(2, '0');
      final hour = timestamp.hour.toString().padLeft(2, '0');
      final minute = timestamp.minute.toString().padLeft(2, '0');
      return '$day/$month/${timestamp.year} $hour:$minute';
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

  Future<void> _exportReport() async {
    final directoryPath = await getDirectoryPath(
      confirmButtonText: 'Select folder',
    );
    if (directoryPath == null) {
      return;
    }

    final csvPath = await _reportService.exportCsv(
      devices: _devices,
      alerts: _alerts,
      anomalies: _anomalies,
      outputDirectory: directoryPath,
    );
    final pdfPath = await _reportService.exportPdf(
      devices: _devices,
      alerts: _alerts,
      anomalies: _anomalies,
      outputDirectory: directoryPath,
    );

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Reports saved: $csvPath, $pdfPath'),
      ),
    );
  }

  void _updateAlertStatus(Alert alert, AlertStatus status) {
    final index = _alerts.indexWhere((item) => item.id == alert.id);
    if (index == -1) {
      return;
    }

    final updated = alert.copyWith(
      status: status,
      resolvedAt: status == AlertStatus.resolved ? DateTime.now() : null,
    );

    setState(() {
      _alerts = List<Alert>.from(_alerts)..[index] = updated;
    });
  }
}
