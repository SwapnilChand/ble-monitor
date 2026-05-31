import 'package:audioplayers/audioplayers.dart';
import 'package:ble_monitor_2/domain/threshold_config.dart';

class AlertService {
  AudioPlayer? _player;
  DateTime? _lastBeepTime;

  void Function()? onBeep;

  void triggerIfNeeded(double bpm, ThresholdConfig config) {
    if (bpm >= config.low && bpm <= config.high) return;
    final now = DateTime.now();
    if (_lastBeepTime != null &&
        now.difference(_lastBeepTime!) < const Duration(seconds: 3)) {
      return;
    }
    _lastBeepTime = now;
    onBeep?.call();

    if (onBeep == null) {
      _playAudio();
    }
  }

  void resetThrottleForTesting() => _lastBeepTime = null;

  Future<void> _playAudio() async {
    try {
      _player ??= AudioPlayer();
      await _player!.play(AssetSource('sounds/beep.wav'));
    } catch (e) {
      print('🔊 AUDIO ERROR: $e');
    }
  }

  void dispose() {
    _player?.dispose();
  }
}
