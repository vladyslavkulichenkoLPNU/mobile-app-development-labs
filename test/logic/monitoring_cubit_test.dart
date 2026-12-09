import 'dart:async';

import 'package:flutter_app/domain/models/sensor_reading.dart';
import 'package:flutter_app/logic/monitoring/monitoring_cubit.dart';
import 'package:flutter_app/logic/monitoring/monitoring_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/mocks.dart';

void main() {
  late MockConnectivityService mockConnectivityService;
  late MockMqttService mockMqttService;
  late StreamController<bool> connectivityController;
  late StreamController<MqttStatus> statusController;
  late StreamController<SensorReading> readingController;
  late MonitoringCubit cubit;

  setUp(() {
    mockConnectivityService = MockConnectivityService();
    mockMqttService = MockMqttService();
    connectivityController = StreamController<bool>.broadcast();
    statusController = StreamController<MqttStatus>.broadcast();
    readingController = StreamController<SensorReading>.broadcast();

    stubMockMqttService(mockMqttService);
    when(() => mockConnectivityService.hasConnection())
        .thenAnswer((_) async => true);
    when(() => mockConnectivityService.onConnectivityChanged)
        .thenAnswer((_) => connectivityController.stream);
    when(() => mockMqttService.status)
        .thenAnswer((_) => statusController.stream);
    when(() => mockMqttService.readings)
        .thenAnswer((_) => readingController.stream);

    cubit = MonitoringCubit(
      connectivityService: mockConnectivityService,
      mqttService: mockMqttService,
    );
  });

  tearDown(() async {
    await cubit.close();
    await connectivityController.close();
    await statusController.close();
    await readingController.close();
  });

  group('MonitoringCubit', () {
    test('initial state reflects current MQTT status and reading', () {
      final reading = SensorReading(
        topic: 'smartsynchub/sensor/temperature',
        payload: '24.5 °C',
        receivedAt: DateTime(2026, 12, 1, 10),
      );
      when(() => mockMqttService.currentStatus)
          .thenReturn(MqttStatus.connected);
      when(() => mockMqttService.latestReading).thenReturn(reading);

      final customCubit = MonitoringCubit(
        connectivityService: mockConnectivityService,
        mqttService: mockMqttService,
      );
      addTearDown(customCubit.close);

      expect(
        customCubit.state,
        MonitoringState(
          mqttStatus: MqttStatus.connected,
          latestReading: reading,
        ),
      );
    });

    test('connects MQTT on online startup and skips when offline', () async {
      cubit.init();
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.isOffline, isFalse);
      verify(() => mockMqttService.connect()).called(1);

      when(() => mockConnectivityService.hasConnection())
          .thenAnswer((_) async => false);
      final offlineCubit = MonitoringCubit(
        connectivityService: mockConnectivityService,
        mqttService: mockMqttService,
      );
      addTearDown(offlineCubit.close);

      offlineCubit.init();
      await Future<void>.delayed(Duration.zero);

      expect(offlineCubit.state.isOffline, isTrue);
      verifyNever(() => mockMqttService.connect());
    });

    test(
      'updates mqttStatus and latestReading on MQTT stream events',
      () async {
        final reading = SensorReading(
          topic: 'smartsynchub/sensor/temperature',
          payload: '26.4 °C',
          receivedAt: DateTime(2026, 12, 1, 14, 22, 5),
        );
        cubit.init();
        await Future<void>.delayed(Duration.zero);

        statusController.add(MqttStatus.connected);
        readingController.add(reading);
        await Future<void>.delayed(Duration.zero);

        expect(cubit.state.mqttStatus, MqttStatus.connected);
        expect(cubit.state.latestReading, reading);
      },
    );

    test(
      'disconnects on offline and increments reconnectSignal only on recovery',
      () async {
        cubit.init();
        await Future<void>.delayed(Duration.zero);
        verify(() => mockMqttService.connect()).called(1);

        connectivityController.add(false);
        await Future<void>.delayed(Duration.zero);
        expect(cubit.state.isOffline, isTrue);
        expect(cubit.state.reconnectSignal, 0);
        verify(() => mockMqttService.disconnect()).called(1);

        connectivityController.add(true);
        await Future<void>.delayed(Duration.zero);
        expect(cubit.state.isOffline, isFalse);
        expect(cubit.state.reconnectSignal, 1);
        verify(() => mockMqttService.connect()).called(1);

        connectivityController.add(true);
        await Future<void>.delayed(Duration.zero);
        expect(cubit.state.reconnectSignal, 1);
        verify(() => mockMqttService.connect()).called(1);
      },
    );

    test(
      'reconnect triggers connect only when online and not active',
      () async {
        cubit.init();
        await Future<void>.delayed(Duration.zero);
        verify(() => mockMqttService.connect()).called(1);

        cubit.reconnect();
        verify(() => mockMqttService.connect()).called(1);

        statusController.add(MqttStatus.connecting);
        await Future<void>.delayed(Duration.zero);
        cubit.reconnect();

        statusController.add(MqttStatus.connected);
        await Future<void>.delayed(Duration.zero);
        cubit.reconnect();

        connectivityController.add(false);
        await Future<void>.delayed(Duration.zero);
        statusController.add(MqttStatus.disconnected);
        await Future<void>.delayed(Duration.zero);
        cubit.reconnect();

        verifyNever(() => mockMqttService.connect());
      },
    );

    test('close cancels connectivity and MQTT subscriptions', () async {
      final singleConnectivity = StreamController<bool>();
      final singleStatus = StreamController<MqttStatus>();
      final singleReading = StreamController<SensorReading>();
      addTearDown(() async {
        await singleConnectivity.close();
        await singleStatus.close();
        await singleReading.close();
      });

      when(() => mockConnectivityService.onConnectivityChanged)
          .thenAnswer((_) => singleConnectivity.stream);
      when(() => mockMqttService.status).thenAnswer((_) => singleStatus.stream);
      when(() => mockMqttService.readings)
          .thenAnswer((_) => singleReading.stream);

      final localCubit = MonitoringCubit(
        connectivityService: mockConnectivityService,
        mqttService: mockMqttService,
      )..init();

      expect(singleConnectivity.hasListener, isTrue);
      expect(singleStatus.hasListener, isTrue);
      expect(singleReading.hasListener, isTrue);

      await localCubit.close();

      expect(singleConnectivity.hasListener, isFalse);
      expect(singleStatus.hasListener, isFalse);
      expect(singleReading.hasListener, isFalse);
    });
  });
}
