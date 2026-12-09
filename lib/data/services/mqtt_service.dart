import 'dart:async';

import 'package:flutter_app/data/services/mqtt_client_factory.dart';
import 'package:flutter_app/data/services/mqtt_message_parser.dart';
import 'package:flutter_app/data/services/mqtt_state_broadcaster.dart';
import 'package:flutter_app/domain/models/sensor_reading.dart';
import 'package:flutter_app/domain/services/i_mqtt_service.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

class MqttService implements IMqttService {
  static const String defaultBroker = 'broker.hivemq.com';
  static const int defaultPort = 1883;
  static const String defaultTopic = 'smartsynchub/sensor/temperature';

  final MqttServerClient _client;
  final String _broker;
  @override
  final String topic;
  final DateTime Function() _now;
  final MqttStateBroadcaster _broadcaster = MqttStateBroadcaster();

  StreamSubscription<List<MqttReceivedMessage<MqttMessage>>>?
  _updatesSubscription;
  int _connectionAttemptId = 0;
  bool _isDisposed = false;

  MqttService({
    MqttServerClient? client,
    String broker = defaultBroker,
    int port = defaultPort,
    this.topic = defaultTopic,
    String? clientId,
    DateTime Function()? now,
  }) : _broker = broker,
       _now = now ?? DateTime.now,
       _client =
           client ??
           MqttClientFactory.create(
             broker: broker,
             port: port,
             clientId: clientId,
           ) {
    _client.onDisconnected = _handleDisconnected;
  }

  @override
  String get broker => _broker;
  @override
  MqttStatus get currentStatus => _broadcaster.currentStatus;
  @override
  SensorReading? get latestReading => _broadcaster.latestReading;
  @override
  Stream<SensorReading> get readings => _broadcaster.readings;
  @override
  Stream<MqttStatus> get status => _broadcaster.status;

  @override
  Future<void> connect() async {
    if (_isDisposed ||
        currentStatus == MqttStatus.connecting ||
        currentStatus == MqttStatus.connected) {
      return;
    }

    final attemptId = ++_connectionAttemptId;
    _broadcaster.emitStatus(MqttStatus.connecting);
    _cancelUpdates();

    try {
      await _client.connect();
    } catch (_) {
      if (!_isDisposed && attemptId == _connectionAttemptId) {
        _failAttempt();
      }
      return;
    }

    if (_isDisposed || attemptId != _connectionAttemptId) {
      _safeDisconnectClient();
      return;
    }

    if (_client.connectionStatus?.state == MqttConnectionState.connected) {
      _client.subscribe(topic, MqttQos.atMostOnce);
      _updatesSubscription = _client.updates?.listen(_handleUpdates);
      _broadcaster.emitStatus(MqttStatus.connected);
    } else {
      _failAttempt();
    }
  }

  void _handleUpdates(List<MqttReceivedMessage<MqttMessage>> messages) {
    if (_isDisposed) return;
    for (final reading in MqttMessageParser.parse(messages, _now)) {
      _broadcaster.emitReading(reading);
    }
  }

  void _handleDisconnected() {
    if (_isDisposed) return;
    _cancelUpdates();
    if (currentStatus != MqttStatus.error &&
        currentStatus != MqttStatus.disconnected) {
      _broadcaster.emitStatus(MqttStatus.disconnected);
    }
  }

  void _failAttempt() {
    _broadcaster.emitStatus(MqttStatus.error);
    _safeDisconnectClient();
  }

  void _cancelUpdates() {
    _updatesSubscription?.cancel();
    _updatesSubscription = null;
  }

  void _safeDisconnectClient() {
    try {
      _client.disconnect();
    } catch (_) {
      // Ignore client disconnect errors during cleanup or failed connects.
    }
  }

  @override
  void disconnect({bool clearReading = false}) {
    if (_isDisposed) return;
    _connectionAttemptId++;
    _cancelUpdates();
    if (clearReading) _broadcaster.clearReading();
    _broadcaster.emitStatus(MqttStatus.disconnected);
    _safeDisconnectClient();
  }

  @override
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _connectionAttemptId++;
    _cancelUpdates();
    _safeDisconnectClient();
    _broadcaster.close();
  }
}
