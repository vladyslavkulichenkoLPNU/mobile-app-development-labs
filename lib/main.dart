import 'package:flutter_app/di/service_locator.dart';
import 'package:flutter_app/domain/models/app_theme_mode.dart';
import 'package:flutter_app/domain/repositories/i_theme_repository.dart';
import 'package:flutter_app/domain/repositories/i_user_repository.dart';
import 'package:flutter_app/logic/theme/theme_cubit.dart';
import 'package:flutter_app/routing/app_routes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initDependencies();

  final currentUser = await sl<IUserRepository>().getCurrentUser();

  runApp(SmartSyncApp(initialRoute: currentUser != null ? '/dashboard' : '/'));
}

class SmartSyncApp extends StatelessWidget {
  static final ThemeData _lightTheme = ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
    useMaterial3: true,
  );
  static final ThemeData _darkTheme = ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.teal,
      brightness: Brightness.dark,
    ),
    useMaterial3: true,
  );

  final String initialRoute;

  const SmartSyncApp({required this.initialRoute, super.key});

  ThemeMode _toFlutterThemeMode(AppThemeMode mode) {
    return switch (mode) {
      AppThemeMode.system => ThemeMode.system,
      AppThemeMode.light => ThemeMode.light,
      AppThemeMode.dark => ThemeMode.dark,
    };
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ThemeCubit>(
      create: (_) => ThemeCubit(themeRepository: sl<IThemeRepository>()),
      child: BlocBuilder<ThemeCubit, AppThemeMode>(
        builder: (context, themeMode) {
          return MaterialApp(
            title: 'Smart Sync Hub',
            theme: _lightTheme,
            darkTheme: _darkTheme,
            themeMode: _toFlutterThemeMode(themeMode),
            themeAnimationDuration: Duration.zero,
            initialRoute: initialRoute,
            routes: buildAppRoutes(),
          );
        },
      ),
    );
  }
}
