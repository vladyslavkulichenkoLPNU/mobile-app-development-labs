import 'package:flashlight_control/flashlight_control.dart';
import 'package:flutter_app/domain/services/i_flashlight_service.dart';
import 'package:flutter_app/logic/flashlight/flashlight_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class FlashlightCubit extends Cubit<FlashlightState> {
  final IFlashlightService _flashlightService;
  int _alertId = 0;

  FlashlightCubit({required this._flashlightService})
    : super(const FlashlightState());

  Future<void> toggle() async {
    if (state.isToggling || isClosed) return;

    emit(
      FlashlightState(
        isOn: state.isOn,
        isToggling: true,
        alertId: state.alertId,
      ),
    );

    try {
      final isOn = await _flashlightService.toggle();
      if (isClosed) return;
      emit(FlashlightState(isOn: isOn, alertId: state.alertId));
    } on FlashlightUnsupportedPlatformException catch (error) {
      _emitAlert(
        kind: FlashlightAlertKind.unsupportedPlatform,
        title: 'Flashlight Not Supported',
        message: _resolveMessage(
          error.message,
          'The hardware flashlight feature is only available on Android '
          'devices.',
        ),
      );
    } on FlashlightHardwareUnavailableException catch (error) {
      _emitAlert(
        kind: FlashlightAlertKind.noHardware,
        title: 'Flashlight Unavailable',
        message: _resolveMessage(
          error.message,
          'This device does not have an available camera flash.',
        ),
      );
    } on FlashlightException catch (error) {
      _emitAlert(
        kind: FlashlightAlertKind.error,
        title: 'Flashlight Error',
        message: _resolveMessage(
          error.message,
          'Could not access the device flashlight. Please try again.',
        ),
      );
    } catch (_) {
      _emitAlert(
        kind: FlashlightAlertKind.error,
        title: 'Flashlight Error',
        message: 'Could not access the device flashlight. Please try again.',
      );
    }
  }

  Future<void> handleBackgrounded() async {
    if (!state.isOn || isClosed) return;

    emit(FlashlightState(alertId: state.alertId));
    try {
      await _flashlightService.turnOff();
    } catch (_) {
      // Never crash on background hardware cleanup.
    }
  }

  String _resolveMessage(String raw, String fallback) {
    final trimmed = raw.trim();
    return trimmed.isNotEmpty ? trimmed : fallback;
  }

  void _emitAlert({
    required FlashlightAlertKind kind,
    required String title,
    required String message,
  }) {
    if (isClosed) return;
    emit(
      FlashlightState(
        isOn: state.isOn,
        alert: FlashlightAlert(kind: kind, title: title, message: message),
        alertId: ++_alertId,
      ),
    );
  }

  @override
  Future<void> close() async {
    if (state.isOn) {
      try {
        await _flashlightService.turnOff();
      } catch (_) {
        // Ignore cleanup errors during cubit disposal.
      }
    }
    return super.close();
  }
}
