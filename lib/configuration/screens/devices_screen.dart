// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import '../models/device.dart';
import '../data/mock_data.dart';
import 'device_detail_screen.dart';

class DevicesScreen extends StatefulWidget {
  final DeviceStatus? filterStatus;
  final String? title;

  const DevicesScreen({Key? key, this.filterStatus, this.title})
      : super(key: key);

  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen> {
  late List<Device> devices;
  String _searchQuery = '';
  DeviceStatus? _activeStatusFilter;

  @override
  void initState() {
    super.initState();
    devices = MockData.getDevices();
    _activeStatusFilter = widget.filterStatus;
  }

  List<Device> get filteredDevices {
    var results = devices;

    if (_activeStatusFilter != null) {
      results = results
          .where((device) => device.status == _activeStatusFilter)
          .toList();
    }

    if (_searchQuery.isEmpty) {
      return results;
    }

    return results.where((device) {
      return device.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          device.type
              .toString()
              .toLowerCase()
              .contains(_searchQuery.toLowerCase());
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title ?? 'Devices'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'Search devices...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          if (_activeStatusFilter != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                children: [
                  Chip(
                    label: Text(_getStatusLabel(_activeStatusFilter!)),
                    avatar: Icon(
                      _activeStatusFilter == DeviceStatus.up
                          ? Icons.check_circle
                          : Icons.error,
                      size: 18,
                      color: _activeStatusFilter == DeviceStatus.up
                          ? Colors.green
                          : Colors.red,
                    ),
                    backgroundColor: _activeStatusFilter == DeviceStatus.up
                        ? Colors.green.withOpacity(0.1)
                        : Colors.red.withOpacity(0.1),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _activeStatusFilter = null;
                      });
                    },
                    child: const Text('Show all'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: filteredDevices.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No devices found',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(8.0),
                    itemCount: filteredDevices.length,
                    itemBuilder: (context, index) {
                      final device = filteredDevices[index];
                      return _buildDeviceCard(device);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceCard(Device device) {
    final isUp = device.status == DeviceStatus.up;
    final statusColor = isUp ? Colors.green : Colors.red;
    final statusText = isUp ? 'UP' : 'DOWN';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DeviceDetailScreen(device: device),
            ),
          );
        },
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _getDeviceColor(device.type).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            _getDeviceIcon(device.type),
            color: _getDeviceColor(device.type),
            size: 28,
          ),
        ),
        title: Text(
          device.name,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              device.ipAddress,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _getDeviceTypeName(device.type),
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: statusColor, width: 1),
          ),
          child: Text(
            statusText,
            style: TextStyle(
              color: statusColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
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

  String _getStatusLabel(DeviceStatus status) {
    return status == DeviceStatus.up ? 'Status: UP' : 'Status: DOWN';
  }
}
