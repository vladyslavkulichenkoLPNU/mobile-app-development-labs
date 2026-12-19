import 'package:equatable/equatable.dart';

enum FlashlightAlertKind { unsupportedPlatform, noHardware, error }

class FlashlightAlert extends Equatable {
  final FlashlightAlertKind kind;
  final String title;
  final String message;

  const FlashlightAlert({
    required this.kind,
    required this.title,
    required this.message,
  });

  @override
  List<Object?> get props => [kind, title, message];
}

class FlashlightState extends Equatable {
  final bool isOn;
  final bool isToggling;
  final FlashlightAlert? alert;
  final int alertId;

  const FlashlightState({
    this.isOn = false,
    this.isToggling = false,
    this.alert,
    this.alertId = 0,
  });

  @override
  List<Object?> get props => [isOn, isToggling, alert, alertId];
}
