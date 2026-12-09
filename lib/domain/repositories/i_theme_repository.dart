import 'package:flutter_app/domain/models/app_theme_mode.dart';

abstract class IThemeRepository {
  AppThemeMode getThemeMode();
  Future<void> setThemeMode(AppThemeMode mode);
}
