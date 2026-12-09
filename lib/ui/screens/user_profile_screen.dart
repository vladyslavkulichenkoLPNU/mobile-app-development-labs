import 'package:flutter_app/domain/models/app_theme_mode.dart';
import 'package:flutter_app/logic/profile/profile_cubit.dart';
import 'package:flutter_app/logic/profile/profile_state.dart';
import 'package:flutter_app/logic/theme/theme_cubit.dart';
import 'package:flutter_app/ui/widgets/async_error_view.dart';
import 'package:flutter_app/ui/widgets/confirm_dialog.dart';
import 'package:flutter_app/ui/widgets/user_profile_content.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class UserProfileScreen extends StatelessWidget {
  const UserProfileScreen({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    final profileCubit = context.read<ProfileCubit>();
    final currentState = profileCubit.state;
    if (currentState is! ProfileLoaded || currentState.isLoggingOut) return;

    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Log Out',
      content: 'Are you sure you want to log out?',
      confirmLabel: 'Log Out',
    );

    if (confirmed && context.mounted) {
      await profileCubit.logout();
    }
  }

  Widget _buildBody(BuildContext context, ProfileState state) {
    return switch (state) {
      ProfileInitial() ||
      ProfileLoading() ||
      ProfileLoggedOut() => const Center(child: CircularProgressIndicator()),
      ProfileError(:final message) => AsyncErrorView(
        message: message,
        onRetry: context.read<ProfileCubit>().loadProfile,
      ),
      ProfileEmpty() => NoSessionView(
        onReturnToStart: () {
          Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
        },
      ),
      ProfileLoaded(:final user, :final isLoggingOut) =>
        BlocBuilder<ThemeCubit, AppThemeMode>(
          builder: (context, themeMode) => UserProfileContent(
            user: user,
            isLoggingOut: isLoggingOut,
            themeMode: themeMode,
            onThemeModeChanged: context.read<ThemeCubit>().setThemeMode,
            onLogout: () => _confirmLogout(context),
          ),
        ),
    };
  }

  bool _shouldListen(ProfileState previous, ProfileState current) {
    if (current is ProfileLoggedOut) return true;
    if (current is! ProfileLoaded || current.actionError == null) {
      return false;
    }
    if (previous is ProfileLoaded) {
      return previous.actionErrorId != current.actionErrorId;
    }
    return true;
  }

  void _handleState(BuildContext context, ProfileState state) {
    if (state is ProfileLoggedOut) {
      Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
      return;
    }
    if (state is ProfileLoaded && state.actionError != null) {
      final colorScheme = Theme.of(context).colorScheme;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              state.actionError!,
              style: TextStyle(color: colorScheme.onError),
            ),
            backgroundColor: colorScheme.error,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hub Settings & Profile')),
      body: BlocConsumer<ProfileCubit, ProfileState>(
        listenWhen: _shouldListen,
        listener: _handleState,
        builder: _buildBody,
      ),
    );
  }
}
