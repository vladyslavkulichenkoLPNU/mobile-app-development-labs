import 'package:flashlight_control/flashlight_control.dart';
import 'package:flutter_app/domain/services/i_flashlight_service.dart';

class FlashlightService implements IFlashlightService {
  const FlashlightService();

  @override
  Future<bool> toggle() => FlashlightControl.toggle();

  @override
  Future<void> turnOff() => FlashlightControl.turnOff();
}
