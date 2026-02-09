// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/device.dart';
import '../models/anomaly.dart';
import '../services/mock_monitoring_api.dart';
import '../services/monitoring_api.dart';
import '../services/refresh_settings.dart';
import 'devices_screen.dart';
import 'anomalies_screen.dart';

class DashboardScreen extends StatefulWidget {
  final String username;

  const DashboardScreen({Key? key, required this.username}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final MonitoringApi _api = MockMonitoringApi();
  final RefreshSettings _refreshSettings = RefreshSettings.instance;

  List<Device> devices = [];
  List<Anomaly> anomalies = [];
  DateTime lastUpdated = DateTime.now();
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
    final newDevices = await _api.fetchDevices();
    final newAnomalies = await _api.fetchAnomalies();

    if (!mounted) {
      return;
    }

    setState(() {
      devices = newDevices;
      anomalies = newAnomalies;
      lastUpdated = DateTime.now();
      _loading = false;
    });
  }

  Future<void> _refreshData() async {
    await _loadData();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Data refreshed'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _resetAutoRefresh() {
    _refreshTimer?.cancel();
    final seconds = _refreshSettings.refreshIntervalSeconds.value;
    _refreshTimer = Timer.periodic(Duration(seconds: seconds), (_) {
      _loadData();
    });
  }

  int get totalDevices => devices.length;
  int get devicesUp => devices.where((d) => d.status == DeviceStatus.up).length;
  int get devicesDown =>
      devices.where((d) => d.status == DeviceStatus.down).length;

  @override
  Widget build(BuildContext context) {
    final greetingName =
        widget.username.trim().isEmpty ? 'User' : widget.username.trim();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          _buildIntervalMenu(),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshData,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  _buildHeroHeader(greetingName),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                    child: Text(
                      'Overview',
                      style: GoogleFonts.getFont('Poppins',
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[800],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: GridView.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: 1.05,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        _buildSummaryTile(
                          title: 'Total Devices',
                          value: totalDevices.toString(),
                          icon: Icons.devices,
                          color: Colors.blue,
                          onTap: () => _openDevices(context, null, 'All Devices'),
                        ),
                        _buildSummaryTile(
                          title: 'Devices UP',
                          value: devicesUp.toString(),
                          icon: Icons.check_circle_outline,
                          color: Colors.green,
                          onTap: () => _openDevices(
                              context, DeviceStatus.up, 'Devices UP'),
                        ),
                        _buildSummaryTile(
                          title: 'Devices DOWN',
                          value: devicesDown.toString(),
                          icon: Icons.error_outline,
                          color: Colors.red,
                          onTap: () => _openDevices(
                              context, DeviceStatus.down, 'Devices DOWN'),
                        ),
                        _buildSummaryTile(
                          title: 'Last Updated',
                          value: _formatShortTime(lastUpdated),
                          icon: Icons.access_time,
                          color: Colors.blueGrey,
                          onTap: _refreshData,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildLastUpdated(),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildAnomalySection(),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
      ),
    );
  }

  Widget _buildHeroHeader(String username) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F4C81), Color(0xFF1E88E5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20,
            top: -30,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: -10,
            bottom: -24,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Selamat datang,',
                  style: GoogleFonts.getFont('Poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withOpacity(0.9),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                username,
                  style: GoogleFonts.getFont('Poppins',
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.wb_sunny_outlined,
                    size: 18,
                    color: Colors.white.withOpacity(0.9),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Semoga hari ini lancar!',
                    style: GoogleFonts.getFont('Poppins',
                      fontSize: 13,
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryTile({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Ink(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 16,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 20,
                ),
              ),
              const Spacer(),
              Text(
                title,
                  style: GoogleFonts.getFont('Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                value,
                  style: GoogleFonts.getFont('Poppins',
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[900],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLastUpdated() {
    final formattedTime =
        '${lastUpdated.hour.toString().padLeft(2, '0')}:${lastUpdated.minute.toString().padLeft(2, '0')}:${lastUpdated.second.toString().padLeft(2, '0')}';
    final formattedDate =
        '${lastUpdated.day}/${lastUpdated.month}/${lastUpdated.year}';

    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.access_time,
            size: 20,
            color: Colors.grey,
          ),
          const SizedBox(width: 8),
          Text(
            'Last updated: $formattedDate at $formattedTime',
                style: GoogleFonts.getFont('Poppins',
              fontSize: 13,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnomalySection() {
    if (anomalies.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.green[50],
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.green[100]! ),
        ),
        child: Row(
          children: [
            Icon(Icons.check_circle_outline, color: Colors.green[700]),
            const SizedBox(width: 8),
            const Expanded(
              child: Text('No anomalies detected in the last refresh.'),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Anomalies',
          style: GoogleFonts.getFont('Poppins',
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Colors.grey[800],
          ),
        ),
        const SizedBox(height: 8),
        ...anomalies.take(3).map(
              (anomaly) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.bolt, color: Colors.orange),
                  title: Text(anomaly.deviceName),
                  subtitle: Text(
                    '${anomaly.metric} spike: ${anomaly.value.toStringAsFixed(1)} Mbps',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => AnomaliesScreen(
                          initialStatus: anomaly.status,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
      ],
    );
  }

  String _formatShortTime(DateTime timestamp) {
    final hour = timestamp.hour.toString().padLeft(2, '0');
    final minute = timestamp.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  void _openDevices(
    BuildContext context,
    DeviceStatus? status,
    String title,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DevicesScreen(
          filterStatus: status,
          title: title,
        ),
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
