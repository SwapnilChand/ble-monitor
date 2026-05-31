import 'package:flutter/material.dart';
import 'package:ble_monitor_2/domain/threshold_config.dart';

enum BpmStatus {
  severeBradycardia,
  bradycardia,
  normal,
  mildTachycardia,
  tachycardia,
}

class BpmAnalyzer {
  static BpmStatus getStatus(double bpm, ThresholdConfig config) {
    if (bpm < config.low - 20) return BpmStatus.severeBradycardia;
    if (bpm < config.low) return BpmStatus.bradycardia;
    if (bpm <= config.high) return BpmStatus.normal;
    if (bpm <= config.high + 20) return BpmStatus.mildTachycardia;
    return BpmStatus.tachycardia;
  }

  static String getLabel(BpmStatus status) {
    switch (status) {
      case BpmStatus.severeBradycardia:
        return '⚠️ Dangerously Low';
      case BpmStatus.bradycardia:
        return '↓ Low — Bradycardia';
      case BpmStatus.normal:
        return '✓ Normal';
      case BpmStatus.mildTachycardia:
        return '↑ Elevated — Mild Tachycardia';
      case BpmStatus.tachycardia:
        return '⚠️ High — Tachycardia';
    }
  }

  static Color getColor(BpmStatus status) {
    switch (status) {
      case BpmStatus.severeBradycardia:
        return Colors.red;
      case BpmStatus.bradycardia:
        return Colors.orange;
      case BpmStatus.normal:
        return Colors.green;
      case BpmStatus.mildTachycardia:
        return Colors.orange;
      case BpmStatus.tachycardia:
        return Colors.red;
    }
  }
}
