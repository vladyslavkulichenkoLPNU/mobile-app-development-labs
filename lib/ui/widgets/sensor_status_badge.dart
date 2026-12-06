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

  (String label, Color color, IconData icon) _statusPresentation() {
    if (isOffline) {
      return ('Offline', Colors.redAccent, Icons.cloud_off);
    }
    return switch (status) {
      MqttStatus.connected => ('Connected', Colors.green, Icons.cloud_done),
      MqttStatus.connecting => ('Connecting...', Colors.orange, Icons.sync),
      MqttStatus.error => (
        'Connection Error',
        Colors.redAccent,
        Icons.error_outline,
      ),
      MqttStatus.disconnected => ('Disconnected', Colors.grey, Icons.cloud_off),
    };
  }

  @override
  Widget build(BuildContext context) {
    final (statusLabel, statusColor, statusIcon) = _statusPresentation();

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
