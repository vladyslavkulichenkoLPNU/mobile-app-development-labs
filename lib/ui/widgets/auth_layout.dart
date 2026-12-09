import 'package:flutter_app/ui/widgets/centered_content.dart';
import 'package:material_ui/material_ui.dart';

class AuthLayout extends StatelessWidget {
  final Widget child;

  const AuthLayout({required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: CenteredContent(child: SingleChildScrollView(child: child)),
        ),
      ),
    );
  }
}
