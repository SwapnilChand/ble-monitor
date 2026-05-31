import 'package:ble_monitor_2/domain/device_connection_state.dart';
import 'package:ble_monitor_2/domain/sensor_reading.dart';
import 'package:ble_monitor_2/domain/threshold_config.dart';
import 'package:ble_monitor_2/services/report_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:ble_monitor_2/domain/bpm_status.dart';

import '../providers/sensor_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connectionAsync = ref.watch(connectionProvider);
    final historyAsync = ref.watch(chartHistoryProvider);
    final connectionState =
        connectionAsync.value ?? DeviceConnectionState.disconnected;
    final history = historyAsync.value ?? <SensorReading>[];

    final threshold = ref.watch(thresholdProvider);
    final currentBpm = history.isNotEmpty ? history.last.value : 0.0;

    final status = BpmAnalyzer.getStatus(currentBpm, threshold);
    final bpmColor = BpmAnalyzer.getColor(status);
    final bpmLabel = BpmAnalyzer.getLabel(status);

    ref.watch(alertProvider);
    final reportServiceProvider = Provider<ReportService>(
      (ref) => ReportService(),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('BPM Monitor'),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'Configure Thresholds',
            onPressed: () => _showThresholdDialog(context, ref),
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            connectionAsync.when(
              data: (connectionState) => Text(
                'Status ${connectionState.name}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: connectionState == DeviceConnectionState.connected
                      ? Colors.green
                      : Colors.grey,
                ),
              ),
              loading: () => const SizedBox.shrink(),
              error: (err, stack) => Text(
                '⚠️ Connection lost — retrying...',
                style: TextStyle(
                  color: Colors.orange,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 40),
            // BPM Number
            if (connectionState == DeviceConnectionState.disconnected)
              const Text(
                'Ready. Please connect device.',
                style: TextStyle(fontSize: 20),
              )
            else if (connectionState == DeviceConnectionState.connecting)
              const CircularProgressIndicator()
            else
              historyAsync.when(
                data: (list) {
                  if (list.isEmpty) {
                    return const Text('Waiting for patient to connect ...');
                  }
                  final currentBpm = list.last.value;

                  return Text(
                    '${currentBpm.toInt()} BPM',
                    style: TextStyle(
                      fontSize: 60,
                      fontWeight: FontWeight.bold,
                      color: bpmColor,
                    ),
                  );
                },
                loading: () => CircularProgressIndicator(),
                error: (err, stack) => const Text('Error'),
              ),
            // Label for the BPM status
            if (connectionState == DeviceConnectionState.connected &&
                history.isNotEmpty)
              Text(bpmLabel, style: TextStyle(fontSize: 18, color: bpmColor)),

            const SizedBox(height: 40),
            // BPM MONITOR CHART
            SizedBox(
              height: 200,
              width: 350,
              child: _buildChart(history, bpmColor),
            ),
            const SizedBox(height: 40),
            // Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: () {
                    ref.invalidate(chartHistoryProvider);
                    ref.read(sensorServiceProvider).connect();
                  },
                  child: const Text('Connect'),
                ),
                const SizedBox(width: 20),
                ElevatedButton(
                  onPressed: () => ref.read(sensorServiceProvider).disconnect(),
                  child: const Text('Disconnect'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Download Reports
            if (connectionState == DeviceConnectionState.disconnected &&
                history.isNotEmpty)
              ElevatedButton.icon(
                icon: const Icon(Icons.download),
                label: const Text('Download Session Report'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade700,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => ref
                    .read(reportServiceProvider)
                    .downloadSessionReport(history, threshold),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildChart(List<SensorReading> history, Color lineColor) {
    List<FlSpot> spots = [];
    for (int i = 0; i < history.length; i++) {
      spots.add(FlSpot(i.toDouble(), history[i].value));
    }

    return LineChart(
      LineChartData(
        minY: 40,
        maxY: 130,
        titlesData: const FlTitlesData(show: false),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: false,
            color: lineColor,
            barWidth: 4,
            dotData: const FlDotData(show: false),
          ),
        ],
      ),
    );
  }

  void _showThresholdDialog(BuildContext context, WidgetRef ref) {
    final current = ref.read(thresholdProvider);
    final lowController = TextEditingController(
      text: current.low.toInt().toString(),
    );
    final highController = TextEditingController(
      text: current.high.toInt().toString(),
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Alert Thresholds'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: lowController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Low threshold',
                suffixText: 'BPM',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: highController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'High threshold',
                suffixText: 'BPM',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final low = double.tryParse(lowController.text);
              final high = double.tryParse(highController.text);
              if (low != null && high != null && low < high) {
                ref.read(thresholdProvider.notifier).state = ThresholdConfig(
                  low: low,
                  high: high,
                );
                Navigator.pop(context);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
