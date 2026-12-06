import 'package:flutter_app/domain/models/sensor_reading.dart';
import 'package:mqtt_client/mqtt_client.dart';

abstract final class MqttMessageParser {
  static List<SensorReading> parse(
    List<MqttReceivedMessage<MqttMessage>> messages,
    DateTime Function() now,
  ) {
    final readings = <SensorReading>[];
    for (final received in messages) {
      final message = received.payload;
      if (message is! MqttPublishMessage) continue;

      final payload = MqttPublishPayload.bytesToStringAsString(
        message.payload.message,
      );
      readings.add(
        SensorReading(
          topic: received.topic,
          payload: payload,
          receivedAt: now(),
        ),
      );
    }
    return readings;
  }
}
