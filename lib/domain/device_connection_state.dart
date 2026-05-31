enum DeviceConnectionState {
  /// Not connected to the device.
  disconnected,

  /// Currently attempting to connect.
  connecting,

  /// Successfully connected.
  connected,

  /// Currently disconnecting.
  disconnecting,

  /// Errors
  error,
}
