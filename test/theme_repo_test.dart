import 'package:flutter_app/data/repositories/hive_theme_repository.dart';
import 'package:flutter_app/domain/models/app_theme_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:mocktail/mocktail.dart';

class MockSettingsBox extends Mock implements Box<String> {}

void main() {
  late MockSettingsBox mockSettingsBox;
  late HiveThemeRepository repository;

  setUp(() {
    mockSettingsBox = MockSettingsBox();
    repository = HiveThemeRepository(mockSettingsBox);
  });

  group('HiveThemeRepository', () {
    test('returns AppThemeMode.system when no value is stored', () {
      when(() => mockSettingsBox.get('theme_mode')).thenReturn(null);

      expect(repository.getThemeMode(), AppThemeMode.system);
    });

    test('returns AppThemeMode.system for unrecognized stored values', () {
      when(() => mockSettingsBox.get('theme_mode')).thenReturn('invalid');

      expect(repository.getThemeMode(), AppThemeMode.system);
    });

    test('returns matching AppThemeMode for each stored mode name', () {
      for (final mode in AppThemeMode.values) {
        when(() => mockSettingsBox.get('theme_mode')).thenReturn(mode.name);

        expect(repository.getThemeMode(), mode);
      }
    });

    test('persists selected mode name in settings box', () async {
      when(() => mockSettingsBox.put(any<dynamic>(), any<String>()))
          .thenAnswer((_) async {});

      for (final mode in AppThemeMode.values) {
        await repository.setThemeMode(mode);
        verify(() => mockSettingsBox.put('theme_mode', mode.name)).called(1);
      }
    });
  });
}
