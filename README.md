# BLE Device Monitor

A Flutter application simulating a BLE medical device dashboard for real-time heart rate monitoring, featuring configurable alerting and session reporting.

## Architecture

The app follows a layered architecture with a strict separation between the data source and the UI.

- **`SensorDataSource` (abstract interface)** defines the contract.
- **`MockBleService`** implements the interface. Swapping this for a `RealBleService` requires changing exactly _one line_ of code in the Riverpod providers. The UI remains untouched.
- **Riverpod** is used for State Management. `StreamProvider` natively bridges the Dart Stream to the UI in just a few lines.
- **DashboardScreen** reacts dynamically to state changes.

## Key Product Decisions

### Configurable Dynamic Thresholds

Different patients have different baselines. Clinicians can adjust the Low and High BPM thresholds directly from the App Bar. The UI colors, status labels, and audio alerts dynamically recalculate based on these user-defined bounds.

### Dynamic BPM Status Classification

Instead of hardcoding clinical states, the system calculates severity relative to the configured thresholds:

- **Dangerously Low:** `< (Low Threshold - 20) bpm`
- **Low (Bradycardia):** `< Low Threshold`
- **Normal Sinus:** `Between Low and High Threshold`
- **Elevated (Mild Tachycardia):** `> High Threshold`
- **High (Tachycardia):** `> (High Threshold + 20) bpm`

### Alert Throttling

Alerts are throttled to once per 3 seconds. In clinical environments, alarm fatigue is a documented patient safety risk. The 3-second window is a deliberate product decision to prevent continuous overlapping beeps.

### Connection Drop Handling & History Window

The `MockBleService` simulates random connection drops every 20–40 seconds. The app automatically retries after 4 seconds, preserving the session history. The rolling chart deliberately shows a 30-second window to show trends without compressing the signal into noise.

### Session Report

Reports are exported as CSV via the native OS Share Sheet rather than a direct file save. This lets clinicians route the report to email, WhatsApp, or EMR systems without the app needing to know the destination in advance.

## Running the App & Tests

```bash
flutter pub get
flutter run
flutter test
```
