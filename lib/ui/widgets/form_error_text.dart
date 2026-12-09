import 'package:material_ui/material_ui.dart';

class FormErrorText extends StatelessWidget {
  final String? message;

  const FormErrorText({required this.message, super.key});

  @override
  Widget build(BuildContext context) {
    final errorMessage = message;
    if (errorMessage == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        errorMessage,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
        textAlign: TextAlign.center,
      ),
    );
  }
}
