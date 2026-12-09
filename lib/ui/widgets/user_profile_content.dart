import 'package:flutter_app/domain/models/app_theme_mode.dart';
import 'package:flutter_app/domain/models/user.dart';
import 'package:flutter_app/ui/widgets/centered_content.dart';
import 'package:flutter_app/ui/widgets/theme_mode_selector.dart';
import 'package:material_ui/material_ui.dart';

class NoSessionView extends StatelessWidget {
  final VoidCallback onReturnToStart;

  const NoSessionView({required this.onReturnToStart, super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'No active user session found.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onReturnToStart,
              child: const Text('Return to Start'),
            ),
          ],
        ),
      ),
    );
  }
}

class UserProfileContent extends StatelessWidget {
  final User user;
  final bool isLoggingOut;
  final AppThemeMode themeMode;
  final ValueChanged<AppThemeMode> onThemeModeChanged;
  final VoidCallback onLogout;

  const UserProfileContent({
    required this.user,
    required this.isLoggingOut,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.onLogout,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final errorColor = Theme.of(context).colorScheme.error;

    return CenteredContent(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Center(
            child: CircleAvatar(
              radius: 50,
              child: Icon(Icons.person, size: 50),
            ),
          ),
          const SizedBox(height: 32),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Full Name'),
            subtitle: Text(user.name),
          ),
          ListTile(
            leading: const Icon(Icons.email_outlined),
            title: const Text('Email Address'),
            subtitle: Text(user.email),
          ),
          const Divider(),
          const SizedBox(height: 16),
          ThemeModeSelector(
            selectedMode: themeMode,
            onChanged: onThemeModeChanged,
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: isLoggingOut ? null : onLogout,
            icon: isLoggingOut
                ? SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: errorColor,
                    ),
                  )
                : Icon(Icons.logout, color: errorColor),
            label: Text('Log Out', style: TextStyle(color: errorColor)),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: errorColor),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
}
