// ignore_for_file: deprecated_member_use

import 'dart:io';

import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/alert.dart';
import '../models/anomaly.dart';
import '../models/device.dart';

class ReportService {
  Future<String> exportCsv({
    required List<Device> devices,
    required List<Alert> alerts,
    required List<Anomaly> anomalies,
    String? outputDirectory,
  }) async {
    final rows = <List<dynamic>>[
      [
        'Type',
        'Device',
        'Metric',
        'Severity',
        'Status',
        'Value',
        'Timestamp',
      ],
    ];

    for (final alert in alerts) {
      rows.add([
        'Alert',
        alert.deviceName,
        alert.metric,
        alert.severity.name,
        alert.status.name,
        alert.message,
        alert.timestamp.toIso8601String(),
      ]);
    }

    for (final anomaly in anomalies) {
      rows.add([
        'Anomaly',
        anomaly.deviceName,
        anomaly.metric,
        anomaly.severity.name,
        'ongoing',
        anomaly.value.toStringAsFixed(2),
        anomaly.timestamp.toIso8601String(),
      ]);
    }

    rows.add(['Summary', '', 'Downtime count', '', '', '', '']);
    final downtimeSummary = _buildDowntimeSummary(alerts);
    downtimeSummary.forEach((deviceName, count) {
      rows.add(['Summary', deviceName, 'Downtime alerts', '', '', count, '']);
    });

    rows.add(['Summary', '', 'Peak bandwidth', '', '', '', '']);
    for (final entry in _buildPeakBandwidth(devices)) {
      rows.add([
        'Summary',
        entry.deviceName,
        'Peak bandwidth',
        '',
        '',
        entry.peakMbps.toStringAsFixed(2),
        '',
      ]);
    }

    final csv = const ListToCsvConverter().convert(rows);
    final directory = await _resolveOutputDirectory(outputDirectory);
    final file = File(
      '${directory.path}${Platform.pathSeparator}monitoring_report.csv',
    );
    await file.writeAsString(csv);
    return file.path;
  }

  Future<String> exportPdf({
    required List<Device> devices,
    required List<Alert> alerts,
    required List<Anomaly> anomalies,
    String? outputDirectory,
  }) async {
    final doc = pw.Document();
    final downtimeSummary = _buildDowntimeSummary(alerts);
    final peakBandwidth = _buildPeakBandwidth(devices);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) {
          return [
            pw.Text('Monitoring Report',
                style:
                    pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 12),
            pw.Text('Devices: ${devices.length}'),
            pw.Text('Alerts: ${alerts.length}'),
            pw.Text('Anomalies: ${anomalies.length}'),
            pw.SizedBox(height: 16),
            pw.Text('Alerts',
                style:
                    pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.Table.fromTextArray(
              headers: ['Device', 'Metric', 'Severity', 'Status', 'Timestamp'],
              data: alerts
                  .map((alert) => [
                        alert.deviceName,
                        alert.metric,
                        alert.severity.name,
                        alert.status.name,
                        alert.timestamp.toIso8601String(),
                      ])
                  .toList(),
            ),
            pw.SizedBox(height: 16),
            pw.Text('Anomalies',
                style:
                    pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.Table.fromTextArray(
              headers: ['Device', 'Metric', 'Value', 'Baseline', 'Timestamp'],
              data: anomalies
                  .map((anomaly) => [
                        anomaly.deviceName,
                        anomaly.metric,
                        anomaly.value.toStringAsFixed(2),
                        anomaly.baseline.toStringAsFixed(2),
                        anomaly.timestamp.toIso8601String(),
                      ])
                  .toList(),
            ),
            pw.SizedBox(height: 16),
            pw.Text('Downtime Summary',
                style:
                    pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.Table.fromTextArray(
              headers: ['Device', 'Downtime alerts'],
              data: downtimeSummary.entries
                  .map((entry) => [entry.key, entry.value])
                  .toList(),
            ),
            pw.SizedBox(height: 16),
            pw.Text('Peak Bandwidth',
                style:
                    pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.Table.fromTextArray(
              headers: ['Device', 'Peak Mbps'],
              data: peakBandwidth
                  .map((entry) => [
                        entry.deviceName,
                        entry.peakMbps.toStringAsFixed(2),
                      ])
                  .toList(),
            ),
          ];
        },
      ),
    );

    final directory = await _resolveOutputDirectory(outputDirectory);
    final file = File(
      '${directory.path}${Platform.pathSeparator}monitoring_report.pdf',
    );
    await file.writeAsBytes(await doc.save());
    return file.path;
  }

  Future<Directory> _resolveOutputDirectory(String? outputDirectory) async {
    if (outputDirectory == null || outputDirectory.trim().isEmpty) {
      return getTemporaryDirectory();
    }
    final directory = Directory(outputDirectory);
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  Map<String, int> _buildDowntimeSummary(List<Alert> alerts) {
    final summary = <String, int>{};
    for (final alert in alerts) {
      if (alert.metric.toLowerCase() != 'ping') {
        continue;
      }
      summary[alert.deviceName] = (summary[alert.deviceName] ?? 0) + 1;
    }
    return summary;
  }

  List<_PeakBandwidth> _buildPeakBandwidth(List<Device> devices) {
    final peaks = <_PeakBandwidth>[];
    for (final device in devices) {
      final metrics = device.metrics;
      if (metrics == null) {
        continue;
      }
      peaks.add(
        _PeakBandwidth(
          deviceName: device.name,
          peakMbps: metrics.networkRxMbps + metrics.networkTxMbps,
        ),
      );
    }
    peaks.sort((a, b) => b.peakMbps.compareTo(a.peakMbps));
    return peaks.take(5).toList();
  }
}

class _PeakBandwidth {
  final String deviceName;
  final double peakMbps;

  const _PeakBandwidth({
    required this.deviceName,
    required this.peakMbps,
  });
}
