import 'dart:async';

import 'package:flutter_app/domain/models/sensor_reading.dart';
import 'package:flutter_app/domain/services/i_connectivity_service.dart';
import 'package:flutter_app/domain/services/i_mqtt_service.dart';
import 'package:flutter_app/logic/monitoring/monitoring_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MonitoringCubit extends Cubit<MonitoringState> {
  final IConnectivityService _connectivityService;
  final IMqttService _mqttService;

  StreamSubscription<bool>? _connectivitySubscription;
  StreamSubscription<MqttStatus>? _mqttStatusSubscription;
  StreamSubscription<SensorReading>? _mqttReadingSubscription;

  MonitoringCubit({
    required this._connectivityService,
    required IMqttService mqttService,
  }) : _mqttService = mqttService,
       super(
         MonitoringState(
           mqttStatus: mqttService.currentStatus,
           latestReading: mqttService.latestReading,
         ),
       );

  void init() {
    if (isClosed) return;

    _mqttStatusSubscription = _mqttService.status.listen((status) {
      if (isClosed) return;
      emit(state.copyWith(mqttStatus: status));
    });
    _mqttReadingSubscription = _mqttService.readings.listen((reading) {
      if (isClosed) return;
      emit(state.copyWith(latestReading: reading));
    });
    _connectivitySubscription = _connectivityService.onConnectivityChanged
        .listen((isOnline) {
          if (isClosed) return;
          final wasOffline = state.isOffline;
          if (isOnline) {
            emit(
              state.copyWith(
                isOffline: false,
                reconnectSignal: wasOffline
                    ? state.reconnectSignal + 1
                    : state.reconnectSignal,
              ),
            );
            unawaited(_mqttService.connect());
          } else {
            emit(state.copyWith(isOffline: true));
            _mqttService.disconnect();
          }
        });
    unawaited(_checkInitialConnectivity());
  }

  Future<void> _checkInitialConnectivity() async {
    final isOnline = await _connectivityService.hasConnection();
    if (isClosed) return;
    emit(state.copyWith(isOffline: !isOnline));
    if (isOnline) {
      unawaited(_mqttService.connect());
    }
  }

  void reconnect() {
    if (isClosed ||
        state.isOffline ||
        state.mqttStatus == MqttStatus.connecting ||
        state.mqttStatus == MqttStatus.connected) {
      return;
    }
    unawaited(_mqttService.connect());
  }

  @override
  Future<void> close() async {
    final connectivityCancel = _connectivitySubscription?.cancel();
    final statusCancel = _mqttStatusSubscription?.cancel();
    final readingCancel = _mqttReadingSubscription?.cancel();
    await connectivityCancel;
    await statusCancel;
    await readingCancel;
    return super.close();
  }
}
