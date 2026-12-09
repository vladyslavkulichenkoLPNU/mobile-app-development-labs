import 'package:flutter_app/logic/flashlight/flashlight_state.dart';
import 'package:material_ui/material_ui.dart';

Future<void> showFlashlightAlertDialog({
  required BuildContext context,
  required FlashlightAlert alert,
}) async {
  final iconData = switch (alert.kind) {
    FlashlightAlertKind.unsupportedPlatform => Icons.devices_other,
    FlashlightAlertKind.noHardware => Icons.flash_off,
    FlashlightAlertKind.error => Icons.error_outline,
  };

  await showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      final colorScheme = Theme.of(dialogContext).colorScheme;
      final iconColor = alert.kind == FlashlightAlertKind.error
          ? colorScheme.error
          : colorScheme.primary;
      return AlertDialog(
        icon: Icon(iconData, color: iconColor, size: 32),
        title: Text(alert.title),
        content: Text(alert.message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
            },
            child: const Text('OK'),
          ),
        ],
      );
    },
  );
}
