import '../models/alert.dart';
import '../models/anomaly.dart';
import '../models/device.dart';
import '../models/time_series.dart';

abstract class MonitoringApi {
  Future<List<Device>> fetchDevices();
  Future<List<Alert>> fetchAlerts();
  Future<List<MetricSeries>> fetchDeviceSeries(
    String deviceId, {
    required Duration interval,
  });
  Future<List<Anomaly>> fetchAnomalies();
}
