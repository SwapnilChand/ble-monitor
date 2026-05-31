import 'dart:io';
import 'package:ble_monitor_2/domain/bpm_status.dart';
import 'package:ble_monitor_2/domain/threshold_config.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../domain/sensor_reading.dart';

class ReportService {
  static String buildCsv(List<SensorReading> readings, ThresholdConfig config) {
    final buffer = StringBuffer();
    buffer.writeln('Timestamp,BPM,Status');
    for (final r in readings) {
      final status = BpmAnalyzer.getStatus(r.value, config);
      final statusLabel = BpmAnalyzer.getLabel(status);

      buffer.writeln(
        '${r.timestamp.toIso8601String()},'
        '${r.value.toStringAsFixed(1)},'
        '$statusLabel',
      );
    }
    return buffer.toString();
  }

  Future<void> downloadSessionReport(
    List<SensorReading> readings,
    ThresholdConfig config,
  ) async {
    final csvContent = buildCsv(readings, config);

    final dir = await getTemporaryDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;

    final file = File('${dir.path}/session_$timestamp.csv');

    await file.writeAsString(csvContent);
    await Share.shareXFiles([
      XFile(file.path, mimeType: 'text/csv'),
    ], subject: 'BPM Session Report');
  }
}
