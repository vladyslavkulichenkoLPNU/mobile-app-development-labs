import 'dart:async';

import 'package:flashlight_control/flashlight_control.dart';
import 'package:flutter_app/logic/flashlight/flashlight_cubit.dart';
import 'package:flutter_app/logic/flashlight/flashlight_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/cubit_test_helper.dart';
import '../helpers/mocks.dart';

void main() {
  late MockFlashlightService mockFlashlightService;
  late FlashlightCubit cubit;

  setUp(() {
    mockFlashlightService = MockFlashlightService();
    when(() => mockFlashlightService.turnOff()).thenAnswer((_) async {});
    cubit = FlashlightCubit(flashlightService: mockFlashlightService);
  });

  tearDown(() async {
    await cubit.close();
  });

  group('FlashlightCubit', () {
    test('initial state has flashlight off and no alert', () {
      expect(cubit.state, const FlashlightState());
    });

    test('toggle turns flashlight ON then OFF', () async {
      when(() => mockFlashlightService.toggle()).thenAnswer((_) async => true);

      final onStates = await collectStates(cubit, cubit.toggle);

      expect(onStates, const [
        FlashlightState(isToggling: true),
        FlashlightState(isOn: true),
      ]);

      when(() => mockFlashlightService.toggle()).thenAnswer((_) async => false);

      final offStates = await collectStates(cubit, cubit.toggle);

      expect(offStates, const [
        FlashlightState(isOn: true, isToggling: true),
        FlashlightState(),
      ]);
    });

    test('emits unsupportedPlatform alert with incrementing alertId', () async {
      when(() => mockFlashlightService.toggle()).thenThrow(
        const FlashlightUnsupportedPlatformException('Android only.'),
      );

      final first = await collectStates(cubit, cubit.toggle);

      expect(first, const [
        FlashlightState(isToggling: true),
        FlashlightState(
          alert: FlashlightAlert(
            kind: FlashlightAlertKind.unsupportedPlatform,
            title: 'Flashlight Not Supported',
            message: 'Android only.',
          ),
          alertId: 1,
        ),
      ]);

      final second = await collectStates(cubit, cubit.toggle);

      expect(second, const [
        FlashlightState(isToggling: true, alertId: 1),
        FlashlightState(
          alert: FlashlightAlert(
            kind: FlashlightAlertKind.unsupportedPlatform,
            title: 'Flashlight Not Supported',
            message: 'Android only.',
          ),
          alertId: 2,
        ),
      ]);
    });

    test('emits noHardware alert on missing flash', () async {
      when(() => mockFlashlightService.toggle()).thenThrow(
        const FlashlightHardwareUnavailableException('No flash unit.'),
      );

      final states = await collectStates(cubit, cubit.toggle);

      expect(states, const [
        FlashlightState(isToggling: true),
        FlashlightState(
          alert: FlashlightAlert(
            kind: FlashlightAlertKind.noHardware,
            title: 'Flashlight Unavailable',
            message: 'No flash unit.',
          ),
          alertId: 1,
        ),
      ]);
    });

    test(
      'emits error alert on FlashlightException and generic error',
      () async {
        when(() => mockFlashlightService.toggle()).thenThrow(
          const FlashlightException(
            code: 'CAMERA_ACCESS_ERROR',
            message: 'Camera busy.',
          ),
        );

        final pluginErrStates = await collectStates(cubit, cubit.toggle);

        expect(pluginErrStates, const [
          FlashlightState(isToggling: true),
          FlashlightState(
            alert: FlashlightAlert(
              kind: FlashlightAlertKind.error,
              title: 'Flashlight Error',
              message: 'Camera busy.',
            ),
            alertId: 1,
          ),
        ]);

        when(() => mockFlashlightService.toggle()).thenThrow(Exception('boom'));

        final genericStates = await collectStates(cubit, cubit.toggle);

        expect(genericStates, const [
          FlashlightState(isToggling: true, alertId: 1),
          FlashlightState(
            alert: FlashlightAlert(
              kind: FlashlightAlertKind.error,
              title: 'Flashlight Error',
              message:
                  'Could not access the device flashlight. Please try again.',
            ),
            alertId: 2,
          ),
        ]);
      },
    );

    test('ignores overlapping toggle calls while toggling', () async {
      final completer = Completer<bool>();
      when(() => mockFlashlightService.toggle())
          .thenAnswer((_) => completer.future);

      final states = await collectStates(cubit, () async {
        final first = cubit.toggle();
        final second = cubit.toggle();
        completer.complete(true);
        await Future.wait([first, second]);
      });

      expect(states, const [
        FlashlightState(isToggling: true),
        FlashlightState(isOn: true),
      ]);
      verify(() => mockFlashlightService.toggle()).called(1);
    });

    test('handleBackgrounded turns off active flashlight safely', () async {
      await cubit.handleBackgrounded();
      verifyNever(() => mockFlashlightService.turnOff());

      when(() => mockFlashlightService.toggle()).thenAnswer((_) async => true);
      await cubit.toggle();
      expect(cubit.state.isOn, isTrue);

      when(() => mockFlashlightService.turnOff()).thenThrow(Exception('hw'));

      final states = await collectStates(cubit, cubit.handleBackgrounded);

      expect(states, const [FlashlightState()]);
      verify(() => mockFlashlightService.turnOff()).called(1);
    });

    test('close turns off flashlight only when active', () async {
      await cubit.close();
      verifyNever(() => mockFlashlightService.turnOff());

      cubit = FlashlightCubit(flashlightService: mockFlashlightService);
      when(() => mockFlashlightService.toggle()).thenAnswer((_) async => true);
      await cubit.toggle();

      await cubit.close();
      verify(() => mockFlashlightService.turnOff()).called(1);
    });
  });
}
