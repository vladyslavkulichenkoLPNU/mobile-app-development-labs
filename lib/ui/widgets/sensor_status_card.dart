import 'package:flutter_app/domain/models/sensor_reading.dart';
import 'package:flutter_app/ui/widgets/sensor_status_badge.dart';
import 'package:material_ui/material_ui.dart';

class SensorStatusCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final MqttStatus status;
  final SensorReading? latestReading;
  final bool isOffline;
  final VoidCallback onReconnect;

  const SensorStatusCard({
    required this.title,
    required this.icon,
    required this.status,
    required this.latestReading,
    required this.isOffline,
    required this.onReconnect,
    super.key,
  });

  String _formatTimestamp(DateTime timestamp) {
    final local = timestamp.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    final ss = local.second.toString().padLeft(2, '0');
    return 'Last received: $hh:$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final reading = latestReading;
    final isConnected = !isOffline && status == MqttStatus.connected;
    final canReconnect = !isOffline && status != MqttStatus.connecting;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(icon, color: colorScheme.primary, size: 22),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              title,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SensorStatusBadge(status: status, isOffline: isOffline),
                      const SizedBox(height: 8),
                      Text(
                        reading != null
                            ? _formatTimestamp(reading.receivedAt)
                            : 'Waiting for sensor data...',
                        style: TextStyle(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: Text(
                    reading?.payload ?? '--',
                    textAlign: TextAlign.end,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: reading == null ? colorScheme.outline : null,
                    ),
                  ),
                ),
              ],
            ),
            if (!isConnected) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: canReconnect ? onReconnect : null,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Reconnect'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
