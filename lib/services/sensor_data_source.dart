import '../domain/sensor_reading.dart';
import '../domain/device_connection_state.dart';

abstract class SensorDataSource {
  Stream<SensorReading> get heartRateStream;
  Stream<DeviceConnectionState> get connectionStream;

  void connect();
  void disconnect();
}
