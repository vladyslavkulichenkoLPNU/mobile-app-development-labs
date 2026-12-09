import 'package:flutter_app/domain/models/sensor_reading.dart';
import 'package:material_ui/material_ui.dart';

class SensorStatusBadge extends StatelessWidget {
  final MqttStatus status;
  final bool isOffline;

  const SensorStatusBadge({
    required this.status,
    required this.isOffline,
    super.key,
  });

  (String label, Color color, IconData icon) _statusPresentation(
    ColorScheme colorScheme,
  ) {
    final isDark = colorScheme.brightness == Brightness.dark;
    if (isOffline) {
      return ('Offline', colorScheme.error, Icons.cloud_off);
    }
    return switch (status) {
      MqttStatus.connected => (
        'Connected',
        isDark ? Colors.green.shade300 : Colors.green.shade700,
        Icons.cloud_done,
      ),
      MqttStatus.connecting => (
        'Connecting...',
        isDark ? Colors.orange.shade300 : Colors.orange.shade800,
        Icons.sync,
      ),
      MqttStatus.error => (
        'Connection Error',
        colorScheme.error,
        Icons.error_outline,
      ),
      MqttStatus.disconnected => (
        'Disconnected',
        colorScheme.outline,
        Icons.cloud_off,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final (statusLabel, statusColor, statusIcon) = _statusPresentation(
      Theme.of(context).colorScheme,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: statusColor),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(statusIcon, size: 14, color: statusColor),
            const SizedBox(width: 4),
            Text(
              statusLabel,
              style: TextStyle(
                color: statusColor,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
