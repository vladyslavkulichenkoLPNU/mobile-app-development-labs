import 'package:flutter_app/domain/models/app_theme_mode.dart';
import 'package:flutter_app/domain/repositories/i_theme_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ThemeCubit extends Cubit<AppThemeMode> {
  final IThemeRepository _themeRepository;

  ThemeCubit({required IThemeRepository themeRepository})
    : _themeRepository = themeRepository,
      super(themeRepository.getThemeMode());

  Future<void> setThemeMode(AppThemeMode mode) async {
    if (isClosed || state == mode) return;
    emit(mode);
    try {
      await _themeRepository.setThemeMode(mode);
    } catch (_) {
      // Keep the selected theme active in memory.
    }
  }
}
