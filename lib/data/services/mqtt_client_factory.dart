import 'dart:math';

import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

abstract final class MqttClientFactory {
  static const int defaultKeepAliveSeconds = 20;
  static const int defaultConnectTimeoutMs = 5000;

  static MqttServerClient create({
    required String broker,
    required int port,
    String? clientId,
  }) {
    final resolvedClientId = clientId ?? generateClientId();
    return MqttServerClient.withPort(broker, resolvedClientId, port)
      ..logging(on: false)
      ..keepAlivePeriod = defaultKeepAliveSeconds
      ..connectTimeoutPeriod = defaultConnectTimeoutMs
      ..connectionMessage = MqttConnectMessage()
          .withClientIdentifier(resolvedClientId)
          .startClean()
          .withWillQos(MqttQos.atMostOnce);
  }

  static String generateClientId() {
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final suffix = Random().nextInt(100000);
    return 'smartsynchub_${timestamp}_$suffix';
  }
}
