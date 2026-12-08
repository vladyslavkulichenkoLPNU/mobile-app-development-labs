import 'package:equatable/equatable.dart';
import 'package:flutter_app/domain/models/sensor_reading.dart';

final class MonitoringState extends Equatable {
  final bool isOffline;
  final MqttStatus mqttStatus;
  final SensorReading? latestReading;
  final int reconnectSignal;

  const MonitoringState({
    this.isOffline = false,
    this.mqttStatus = MqttStatus.disconnected,
    this.latestReading,
    this.reconnectSignal = 0,
  });

  MonitoringState copyWith({
    bool? isOffline,
    MqttStatus? mqttStatus,
    SensorReading? latestReading,
    int? reconnectSignal,
  }) {
    return MonitoringState(
      isOffline: isOffline ?? this.isOffline,
      mqttStatus: mqttStatus ?? this.mqttStatus,
      latestReading: latestReading ?? this.latestReading,
      reconnectSignal: reconnectSignal ?? this.reconnectSignal,
    );
  }

  @override
  List<Object?> get props => [
    isOffline,
    mqttStatus,
    latestReading,
    reconnectSignal,
  ];
}
