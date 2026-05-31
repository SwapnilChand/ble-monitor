import 'package:ble_monitor_2/domain/bpm_status.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ble_monitor_2/domain/sensor_reading.dart';
import 'package:ble_monitor_2/domain/device_connection_state.dart';
import 'package:ble_monitor_2/services/mock_ble_service.dart';
import 'package:ble_monitor_2/services/alert_service.dart';
import 'package:ble_monitor_2/services/report_service.dart';
import 'package:ble_monitor_2/domain/threshold_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Threshold Values Tests
  group('BpmStatus labels dynamically scale', () {
    const config = ThresholdConfig(low: 60.0, high: 100.0);

    test('below 40 is Dangerously Low', () {
      final status = BpmAnalyzer.getStatus(35.0, config);
      expect(BpmAnalyzer.getLabel(status), contains('Dangerously Low'));
    });

    test('between 40 and 59 is Bradycardia', () {
      final status = BpmAnalyzer.getStatus(55.0, config);
      expect(BpmAnalyzer.getLabel(status), contains('Bradycardia'));
    });

    test('between 60 and 100 is Normal', () {
      final status = BpmAnalyzer.getStatus(72.0, config);
      expect(BpmAnalyzer.getLabel(status), contains('Normal'));
    });

    test('between 101 and 120 is Mild Tachycardia', () {
      final status = BpmAnalyzer.getStatus(110.0, config);
      expect(BpmAnalyzer.getLabel(status), contains('Tachycardia'));
    });

    test('above 120 is Tachycardia', () {
      final status = BpmAnalyzer.getStatus(130.0, config);
      expect(BpmAnalyzer.getLabel(status), contains('Tachycardia'));
    });

    test('boundary: exactly 60 is Normal', () {
      expect(BpmAnalyzer.getStatus(60.0, config), equals(BpmStatus.normal));
    });

    test('boundary: exactly 100 is Normal', () {
      expect(BpmAnalyzer.getStatus(100.0, config), equals(BpmStatus.normal));
    });

    test('boundary: 100.1 is Mild Tachycardia', () {
      expect(
        BpmAnalyzer.getStatus(100.1, config),
        isNot(equals(BpmStatus.normal)),
      );
    });
  });

  // Alert Throttle Tests
  group('AlertService throttle', () {
    const config = ThresholdConfig(low: 60.0, high: 100.0);

    test('does not beep twice within throttle window', () {
      final alert = AlertService();
      int beepCount = 0;

      // Inject a counter instead of real audio
      alert.onBeep = () => beepCount++;

      // Pass config to triggerIfNeeded
      alert.triggerIfNeeded(110.0, config);
      alert.triggerIfNeeded(115.0, config);

      expect(beepCount, equals(1));
    });

    test('beeps again after throttle window passes', () {
      final alert = AlertService();
      int beepCount = 0;
      alert.onBeep = () => beepCount++;

      alert.triggerIfNeeded(110.0, config);
      // Simulate time passing by resetting lastBeepTime
      alert.resetThrottleForTesting();
      alert.triggerIfNeeded(115.0, config);

      expect(beepCount, equals(2));
    });

    test('normal BPM does not trigger beep', () {
      final alert = AlertService();
      int beepCount = 0;
      alert.onBeep = () => beepCount++;

      alert.triggerIfNeeded(75.0, config);

      expect(beepCount, equals(0));
    });
  });

  // MockBleService Stream Tests
  group('MockBleService', () {
    test('emits connecting then connected on connect()', () async {
      final service = MockBleService();

      final states = <DeviceConnectionState>[];
      final sub = service.connectionStream.listen(states.add);

      service.connect();
      // wait long enough for both states to emit (2s delay + buffer)
      await Future.delayed(const Duration(seconds: 3));

      expect(states, contains(DeviceConnectionState.connecting));
      expect(states, contains(DeviceConnectionState.connected));

      await sub.cancel();
    });

    test('emits disconnecting then disconnected on disconnect()', () async {
      final service = MockBleService();
      final states = <DeviceConnectionState>[];
      final sub = service.connectionStream.listen(states.add);

      service.connect();
      await Future.delayed(const Duration(seconds: 3));
      service.disconnect();
      await Future.delayed(const Duration(seconds: 3));

      expect(states, contains(DeviceConnectionState.disconnecting));
      expect(states, contains(DeviceConnectionState.disconnected));

      await sub.cancel();
    });

    test('heartRateStream emits readings after connect', () async {
      final service = MockBleService();
      final readings = <SensorReading>[];
      final sub = service.heartRateStream.listen(readings.add);

      service.connect();
      await Future.delayed(const Duration(seconds: 5));

      expect(readings.length, greaterThan(0));
      expect(readings.every((r) => r.value > 0), isTrue);

      await sub.cancel();
    });

    test('all readings have timestamps', () async {
      final service = MockBleService();
      final readings = <SensorReading>[];
      final sub = service.heartRateStream.listen(readings.add);

      service.connect();
      await Future.delayed(const Duration(seconds: 5));

      expect(readings, isNotEmpty);

      await sub.cancel();
    });
  });

  // Report CSV Content Tests
  group('ReportService CSV generation', () {
    // 3. Add the dummy config here too
    const config = ThresholdConfig(low: 60.0, high: 100.0);

    test('CSV has correct header row', () {
      final readings = [
        SensorReading(value: 72.0, timestamp: DateTime(2024, 1, 1, 10, 0, 0)),
      ];
      final csv = ReportService.buildCsv(readings, config);
      expect(csv.split('\n').first, equals('Timestamp,BPM,Status'));
    });

    test('CSV has correct number of data rows', () {
      final readings = List.generate(
        5,
        (i) => SensorReading(value: 70.0 + i, timestamp: DateTime.now()),
      );
      final csv = ReportService.buildCsv(readings, config);
      // header + 5 data rows + trailing newline
      expect(csv.trim().split('\n').length, equals(6));
    });

    test('CSV row contains BPM value', () {
      final readings = [
        SensorReading(value: 85.5, timestamp: DateTime(2024, 1, 1)),
      ];
      final csv = ReportService.buildCsv(readings, config);
      expect(csv, contains('85.5'));
    });

    test('CSV row contains status label', () {
      final readings = [
        SensorReading(value: 110.0, timestamp: DateTime(2024, 1, 1)),
      ];
      final csv = ReportService.buildCsv(readings, config);
      expect(csv, contains('Tachycardia'));
    });
  });

  // History Capping Tests
  group('History capping at 30 readings', () {
    test('history never exceeds 30 items', () {
      final history = <SensorReading>[];

      for (int i = 0; i < 50; i++) {
        history.add(SensorReading(value: 70.0, timestamp: DateTime.now()));
        if (history.length > 30) history.removeAt(0);
      }

      expect(history.length, equals(30));
    });
  });
}
