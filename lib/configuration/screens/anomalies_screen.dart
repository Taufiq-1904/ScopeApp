// ignore_for_file: use_super_parameters

import 'dart:async';

import 'package:flutter/material.dart';
import '../models/anomaly.dart';
import '../models/device.dart';
import '../services/mock_monitoring_api.dart';
import '../services/monitoring_api.dart';
import '../services/refresh_settings.dart';
import 'device_detail_screen.dart';

class AnomaliesScreen extends StatefulWidget {
  final AnomalyStatus? initialStatus;

  const AnomaliesScreen({Key? key, this.initialStatus}) : super(key: key);

  @override
  State<AnomaliesScreen> createState() => _AnomaliesScreenState();
}

class _AnomaliesScreenState extends State<AnomaliesScreen> {
  final MonitoringApi _api = MockMonitoringApi();
  final RefreshSettings _refreshSettings = RefreshSettings.instance;

  List<Anomaly> _anomalies = [];
  List<Device> _devices = [];
  AnomalyStatus? _statusFilter;
  Timer? _refreshTimer;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _statusFilter = widget.initialStatus;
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
    final anomalies = await _api.fetchAnomalies();

    if (!mounted) {
      return;
    }

    setState(() {
      _devices = devices;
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

  List<Anomaly> get _filteredAnomalies {
    if (_statusFilter == null) {
      return _anomalies;
    }
    return _anomalies.where((item) => item.status == _statusFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Anomalies'),
        actions: [_buildIntervalMenu()],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _buildAnomalyList(),
      ),
    );
  }

  Widget _buildAnomalyList() {
    if (_filteredAnomalies.isEmpty) {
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
              'No anomalies',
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
      itemCount: _filteredAnomalies.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return _buildStatusFilter();
        }
        final anomaly = _filteredAnomalies[index - 1];
        return _buildAnomalyCard(anomaly);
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
            selected: _statusFilter == AnomalyStatus.ongoing,
            onSelected: (_) {
              setState(() {
                _statusFilter = AnomalyStatus.ongoing;
              });
            },
          ),
          ChoiceChip(
            label: const Text('Resolved'),
            selected: _statusFilter == AnomalyStatus.resolved,
            onSelected: (_) {
              setState(() {
                _statusFilter = AnomalyStatus.resolved;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAnomalyCard(Anomaly anomaly) {
    final statusText =
        anomaly.status == AnomalyStatus.resolved ? 'RESOLVED' : 'ONGOING';
    final statusColor =
        anomaly.status == AnomalyStatus.resolved ? Colors.green : Colors.orange;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ListTile(
        leading: const Icon(Icons.bolt, color: Colors.orange),
        title: Text(anomaly.deviceName),
        subtitle: Text(
          '${anomaly.metric} spike: ${anomaly.value.toStringAsFixed(1)} Mbps',
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
        onTap: () {
          final targetDevice = _devices.firstWhere(
            (device) => device.id == anomaly.deviceId,
            orElse: () => _devices.isNotEmpty
                ? _devices.first
                : Device(
                    id: 'unknown',
                    name: 'Unknown Device',
                    type: DeviceType.server,
                    ipAddress: '-/-',
                    status: DeviceStatus.down,
                  ),
          );

          if (targetDevice.id == 'unknown') {
            return;
          }

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DeviceDetailScreen(device: targetDevice),
            ),
          );
        },
      ),
    );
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
