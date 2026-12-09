import 'package:material_ui/material_ui.dart';

class OfflineBanner extends StatelessWidget {
  final bool isOffline;

  const OfflineBanner({required this.isOffline, super.key});

  @override
  Widget build(BuildContext context) {
    if (!isOffline) {
      return const SizedBox.shrink();
    }

    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: double.infinity,
      child: ColoredBox(
        color: colorScheme.error,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.wifi_off, color: colorScheme.onError, size: 18),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'No internet connection — limited offline mode',
                  style: TextStyle(
                    color: colorScheme.onError,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
