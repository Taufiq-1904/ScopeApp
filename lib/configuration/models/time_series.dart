class TimeSeriesPoint {
  final DateTime timestamp;
  final double value;

  const TimeSeriesPoint({
    required this.timestamp,
    required this.value,
  });
}

class MetricSeries {
  final String metric;
  final List<TimeSeriesPoint> points;

  const MetricSeries({
    required this.metric,
    required this.points,
  });
}
