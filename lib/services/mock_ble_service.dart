import 'dart:async';
import 'dart:math';

import '../domain/sensor_reading.dart';
import '../domain/device_connection_state.dart';
import 'sensor_data_source.dart';

class MockBleService implements SensorDataSource {
  final _heartRateController = StreamController<SensorReading>.broadcast();
  final _connectionController =
      StreamController<DeviceConnectionState>.broadcast();

  Timer? _timer;
  bool _userDisconnected = false;
  Timer? _dropTimer;

  final Random _random = Random();

  @override
  Stream<SensorReading> get heartRateStream => _heartRateController.stream;
  @override
  Stream<DeviceConnectionState> get connectionStream =>
      _connectionController.stream;

  @override
  void connect() {
    //initiating connection
    _connectionController.add(DeviceConnectionState.connecting);

    //simulate bluetooth connection delay by delaying by 2 seconds and then setting state to connected
    Future.delayed(const Duration(seconds: 2), () {
      _connectionController.add(DeviceConnectionState.connected);
      _startStreamingData();
      _scheduleRandomDrop();
    });
  }

  @override
  void disconnect() {
    //removing connection
    _userDisconnected = true;
    _timer?.cancel();
    _connectionController.add(DeviceConnectionState.disconnecting);

    //simulate bluetooth connection delay by delaying by 2 seconds and then setting state to disconnected
    Future.delayed(const Duration(seconds: 2), () {
      _connectionController.add(DeviceConnectionState.disconnected);
    });
  }

  void _startStreamingData() {
    _timer?.cancel();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final scenario = _random.nextInt(10);
      double finalBpm;

      if (scenario == 0) {
        // 10% chance: bradycardia (40–59)
        finalBpm = 40 + _random.nextDouble() * 19;
      } else if (scenario <= 2) {
        // 20% chance: tachycardia (101–130)
        finalBpm = 101 + _random.nextDouble() * 29;
      } else {
        // 70% chance: normal (65–95)
        finalBpm = 65 + _random.nextDouble() * 30;
      }

      _heartRateController.add(
        SensorReading(value: finalBpm, timestamp: DateTime.now()),
      );
    });
  }

  void _scheduleRandomDrop() {
    _dropTimer?.cancel();
    // drop happens randomly between 20–40 seconds
    final dropIn = 20 + _random.nextInt(20);
    _dropTimer = Timer(Duration(seconds: dropIn), _simulateDrop);
  }

  void _simulateDrop() {
    _timer?.cancel();
    _connectionController.add(DeviceConnectionState.error);

    // auto-retry after 4 seconds
    Future.delayed(const Duration(seconds: 4), () {
      if (_userDisconnected) return; // don't retry if user chose to disconnect
      _connectionController.add(DeviceConnectionState.connecting);
      Future.delayed(const Duration(seconds: 2), () {
        _connectionController.add(DeviceConnectionState.connected);
        _startStreamingData();
        _scheduleRandomDrop();
      });
    });
  }
}
