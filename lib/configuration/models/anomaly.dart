enum AnomalySeverity {
  warning,
}

enum AnomalyStatus {
  ongoing,
  resolved,
}

class Anomaly {
  final String id;
  final String deviceId;
  final String deviceName;
  final String metric;
  final double value;
  final double baseline;
  final DateTime timestamp;
  final AnomalySeverity severity;
  final AnomalyStatus status;
  final DateTime? resolvedAt;

  const Anomaly({
    required this.id,
    required this.deviceId,
    required this.deviceName,
    required this.metric,
    required this.value,
    required this.baseline,
    required this.timestamp,
    required this.severity,
    this.status = AnomalyStatus.ongoing,
    this.resolvedAt,
  });

  Anomaly copyWith({
    AnomalyStatus? status,
    DateTime? resolvedAt,
  }) {
    return Anomaly(
      id: id,
      deviceId: deviceId,
      deviceName: deviceName,
      metric: metric,
      value: value,
      baseline: baseline,
      timestamp: timestamp,
      severity: severity,
      status: status ?? this.status,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }
}
