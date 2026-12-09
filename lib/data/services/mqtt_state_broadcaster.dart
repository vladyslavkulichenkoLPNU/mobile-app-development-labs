import 'dart:async';

import 'package:flutter_app/domain/models/sensor_reading.dart';

class MqttStateBroadcaster {
  final StreamController<SensorReading> _readingsController =
      StreamController<SensorReading>.broadcast();
  final StreamController<MqttStatus> _statusController =
      StreamController<MqttStatus>.broadcast();

  MqttStatus _currentStatus = MqttStatus.disconnected;
  SensorReading? _latestReading;

  MqttStatus get currentStatus => _currentStatus;
  SensorReading? get latestReading => _latestReading;
  Stream<SensorReading> get readings => _readingsController.stream;
  Stream<MqttStatus> get status => _statusController.stream;

  void emitStatus(MqttStatus status) {
    _currentStatus = status;
    if (!_statusController.isClosed) {
      _statusController.add(status);
    }
  }

  void emitReading(SensorReading reading) {
    _latestReading = reading;
    if (!_readingsController.isClosed) {
      _readingsController.add(reading);
    }
  }

  void clearReading() {
    _latestReading = null;
  }

  void close() {
    if (!_readingsController.isClosed) {
      _readingsController.close();
    }
    if (!_statusController.isClosed) {
      _statusController.close();
    }
  }
}
