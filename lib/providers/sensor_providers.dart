import 'package:ble_monitor_2/domain/threshold_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../domain/sensor_reading.dart';
import '../domain/device_connection_state.dart';
import '../services/sensor_data_source.dart';
import '../services/mock_ble_service.dart';
import '../services/alert_service.dart';

final sensorServiceProvider = Provider<SensorDataSource>((ref) {
  return MockBleService();
});

final alertServiceProvider = Provider<AlertService>((ref) {
  return AlertService();
});

final connectionProvider = StreamProvider<DeviceConnectionState>((ref) {
  return ref.watch(sensorServiceProvider).connectionStream;
});

final chartHistoryProvider = StreamProvider<List<SensorReading>>((ref) async* {
  final stream = ref.watch(sensorServiceProvider).heartRateStream;

  final List<SensorReading> bpmHistory = [];
  await for (final reading in stream) {
    bpmHistory.add(reading);

    if (bpmHistory.length > 30) {
      bpmHistory.removeAt(0);
    }

    yield bpmHistory.toList();
  }
});

final thresholdProvider = StateProvider<ThresholdConfig>((ref) {
  return const ThresholdConfig(low: 60.0, high: 100.0);
});

final alertProvider = Provider<void>((ref) {
  final historyAsync = ref.watch(chartHistoryProvider);
  final threshold = ref.watch(thresholdProvider);
  if (historyAsync.hasValue && historyAsync.value!.isNotEmpty) {
    final currentReading = historyAsync.value!.last;

    ref
        .read(alertServiceProvider)
        .triggerIfNeeded(currentReading.value, threshold);
  }
});
