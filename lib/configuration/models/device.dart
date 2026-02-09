enum DeviceType {
  server,
  router,
  switchDevice,
}

enum DeviceStatus {
  up,
  down,
}

class DeviceMetrics {
  final double cpuUsage;
  final double memoryUsage;
  final double diskUsage;
  final double networkRxMbps;
  final double networkTxMbps;
  final double latencyMs;
  final double packetLossPercent;
  final Duration uptime;

  DeviceMetrics({
    required this.cpuUsage,
    required this.memoryUsage,
    required this.diskUsage,
    required this.networkRxMbps,
    required this.networkTxMbps,
    this.latencyMs = 0,
    this.packetLossPercent = 0,
    required this.uptime,
  });

  factory DeviceMetrics.fromJson(Map<String, dynamic> json) {
    final uptimeSeconds = json['uptimeSeconds'];
    final parsedUptimeSeconds = uptimeSeconds is num
        ? uptimeSeconds.toInt()
        : int.tryParse(uptimeSeconds.toString()) ?? 0;

    return DeviceMetrics(
      cpuUsage: (json['cpuUsage'] as num).toDouble(),
      memoryUsage: (json['memoryUsage'] as num).toDouble(),
      diskUsage: (json['diskUsage'] as num).toDouble(),
      networkRxMbps: (json['networkRxMbps'] as num).toDouble(),
      networkTxMbps: (json['networkTxMbps'] as num).toDouble(),
        latencyMs: json['latencyMs'] != null
          ? (json['latencyMs'] as num).toDouble()
          : 0,
        packetLossPercent: json['packetLossPercent'] != null
          ? (json['packetLossPercent'] as num).toDouble()
          : 0,
      uptime: Duration(seconds: parsedUptimeSeconds),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'cpuUsage': cpuUsage,
      'memoryUsage': memoryUsage,
      'diskUsage': diskUsage,
      'networkRxMbps': networkRxMbps,
      'networkTxMbps': networkTxMbps,
      'latencyMs': latencyMs,
      'packetLossPercent': packetLossPercent,
      'uptimeSeconds': uptime.inSeconds,
    };
  }
}

class Device {
  final String id;
  final String name;
  final DeviceType type;
  final String ipAddress;
  final DeviceStatus status;
  final DeviceMetrics? metrics;

  Device({
    required this.id,
    required this.name,
    required this.type,
    required this.ipAddress,
    required this.status,
    this.metrics,
  });

  factory Device.fromJson(Map<String, dynamic> json) {
    return Device(
      id: json['id'],
      name: json['name'],
      type: _parseDeviceType(json['type']),
      ipAddress: json['ipAddress'],
      status: json['status'] == 'up' ? DeviceStatus.up : DeviceStatus.down,
      metrics: json['metrics'] != null
          ? DeviceMetrics.fromJson(json['metrics'])
          : null,
    );
  }

  static DeviceType _parseDeviceType(String type) {
    switch (type.toLowerCase()) {
      case 'server':
        return DeviceType.server;
      case 'router':
        return DeviceType.router;
      case 'switch':
        return DeviceType.switchDevice;
      default:
        return DeviceType.server;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type.toString().split('.').last,
      'ipAddress': ipAddress,
      'status': status == DeviceStatus.up ? 'up' : 'down',
      if (metrics != null) 'metrics': metrics!.toJson(),
    };
  }
}
