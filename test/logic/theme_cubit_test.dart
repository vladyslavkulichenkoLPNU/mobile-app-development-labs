import 'package:flutter_app/domain/models/app_theme_mode.dart';
import 'package:flutter_app/logic/theme/theme_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/cubit_test_helper.dart';
import '../helpers/mocks.dart';

void main() {
  late MockThemeRepository mockThemeRepository;
  late ThemeCubit cubit;

  setUpAll(() {
    registerFallbackValue(AppThemeMode.system);
  });

  setUp(() {
    mockThemeRepository = MockThemeRepository();
    when(() => mockThemeRepository.getThemeMode())
        .thenReturn(AppThemeMode.system);
    when(() => mockThemeRepository.setThemeMode(any()))
        .thenAnswer((_) async {});
    cubit = ThemeCubit(themeRepository: mockThemeRepository);
  });

  tearDown(() async {
    await cubit.close();
  });

  group('ThemeCubit', () {
    test('initial state matches repository theme mode', () {
      when(() => mockThemeRepository.getThemeMode())
          .thenReturn(AppThemeMode.dark);

      final darkCubit = ThemeCubit(themeRepository: mockThemeRepository);
      addTearDown(darkCubit.close);

      expect(darkCubit.state, AppThemeMode.dark);
    });

    test('setThemeMode emits new mode and persists it', () async {
      final states = await collectStates(cubit, () async {
        await cubit.setThemeMode(AppThemeMode.dark);
        await cubit.setThemeMode(AppThemeMode.light);
      });

      expect(states, const [AppThemeMode.dark, AppThemeMode.light]);
      verify(() => mockThemeRepository.setThemeMode(AppThemeMode.dark))
          .called(1);
      verify(() => mockThemeRepository.setThemeMode(AppThemeMode.light))
          .called(1);
    });

    test('setThemeMode does nothing when selecting current mode', () async {
      final states = await collectStates(
        cubit,
        () => cubit.setThemeMode(AppThemeMode.system),
      );

      expect(states, isEmpty);
      verifyNever(() => mockThemeRepository.setThemeMode(any()));
    });

    test('keeps emitted mode even if persistence throws', () async {
      when(() => mockThemeRepository.setThemeMode(any()))
          .thenThrow(Exception('disk error'));

      final states = await collectStates(
        cubit,
        () => cubit.setThemeMode(AppThemeMode.dark),
      );

      expect(states, const [AppThemeMode.dark]);
      expect(cubit.state, AppThemeMode.dark);
    });
  });
}
