import 'package:flutter_app/domain/models/app_theme_mode.dart';
import 'package:flutter_app/domain/repositories/i_theme_repository.dart';
import 'package:hive_ce/hive_ce.dart';

class HiveThemeRepository implements IThemeRepository {
  static const String _themeModeKey = 'theme_mode';
  final Box<String> _settingsBox;

  const HiveThemeRepository(this._settingsBox);

  @override
  AppThemeMode getThemeMode() {
    final raw = _settingsBox.get(_themeModeKey);
    return AppThemeMode.values.firstWhere(
      (mode) => mode.name == raw,
      orElse: () => AppThemeMode.system,
    );
  }

  @override
  Future<void> setThemeMode(AppThemeMode mode) async {
    await _settingsBox.put(_themeModeKey, mode.name);
  }
}
