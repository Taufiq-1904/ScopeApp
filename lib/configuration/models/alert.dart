enum AlertSeverity {
  critical,
  warning,
}

enum AlertStatus {
  ongoing,
  resolved,
}

class Alert {
  final String id;
  final AlertSeverity severity;
  final AlertStatus status;
  final String metric;
  final String message;
  final String deviceName;
  final DateTime timestamp;
  final DateTime? resolvedAt;

  Alert({
    required this.id,
    required this.severity,
    required this.status,
    required this.metric,
    required this.message,
    required this.deviceName,
    required this.timestamp,
    this.resolvedAt,
  });

  Alert copyWith({
    AlertStatus? status,
    DateTime? resolvedAt,
  }) {
    return Alert(
      id: id,
      severity: severity,
      status: status ?? this.status,
      metric: metric,
      message: message,
      deviceName: deviceName,
      timestamp: timestamp,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }

  factory Alert.fromJson(Map<String, dynamic> json) {
    return Alert(
      id: json['id'],
      severity: json['severity'] == 'critical'
        ? AlertSeverity.critical
        : AlertSeverity.warning,
      status: json['status'] == 'resolved'
        ? AlertStatus.resolved
        : AlertStatus.ongoing,
      metric: json['metric'],
      message: json['message'],
      deviceName: json['deviceName'],
      timestamp: DateTime.parse(json['timestamp']),
      resolvedAt: json['resolvedAt'] != null
        ? DateTime.parse(json['resolvedAt'])
        : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'severity': severity == AlertSeverity.critical ? 'critical' : 'warning',
      'status': status == AlertStatus.resolved ? 'resolved' : 'ongoing',
      'metric': metric,
      'message': message,
      'deviceName': deviceName,
      'timestamp': timestamp.toIso8601String(),
      if (resolvedAt != null) 'resolvedAt': resolvedAt!.toIso8601String(),
    };
  }
}
