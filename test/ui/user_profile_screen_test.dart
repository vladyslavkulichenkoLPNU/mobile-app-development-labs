import 'dart:async';

import 'package:flutter_app/domain/exceptions/api_exception.dart';
import 'package:flutter_app/domain/models/app_theme_mode.dart';
import 'package:flutter_app/domain/models/user.dart';
import 'package:flutter_app/logic/profile/profile_cubit.dart';
import 'package:flutter_app/logic/theme/theme_cubit.dart';
import 'package:flutter_app/ui/screens/user_profile_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/mocks.dart';

void main() {
  late MockAuthRepository mockAuthRepository;
  late MockRoutineRepository mockRoutineRepository;
  late MockMqttService mockMqttService;
  late MockThemeRepository mockThemeRepository;

  setUpAll(() {
    registerFallbackValue(AppThemeMode.system);
  });

  setUp(() {
    mockAuthRepository = MockAuthRepository();
    mockRoutineRepository = MockRoutineRepository();
    mockMqttService = MockMqttService();
    mockThemeRepository = MockThemeRepository();
    stubMockMqttService(mockMqttService);
    when(() => mockRoutineRepository.clearCache()).thenAnswer((_) async {});
    when(() => mockThemeRepository.getThemeMode())
        .thenReturn(AppThemeMode.system);
    when(() => mockThemeRepository.setThemeMode(any()))
        .thenAnswer((_) async {});
  });

  Widget buildProfileScreen() {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ProfileCubit>(
          create: (_) => ProfileCubit(
            userRepository: mockAuthRepository,
            routineRepository: mockRoutineRepository,
            mqttService: mockMqttService,
          )..loadProfile(),
        ),
        BlocProvider<ThemeCubit>(
          create: (_) => ThemeCubit(themeRepository: mockThemeRepository),
        ),
      ],
      child: const UserProfileScreen(),
    );
  }

  Future<void> pumpProfileScreen(WidgetTester tester, {User? user}) async {
    when(() => mockAuthRepository.getCurrentUser())
        .thenAnswer((_) async => user);

    await tester.pumpWidget(
      MaterialApp(
        initialRoute: '/profile',
        routes: {
          '/': (_) => const Scaffold(body: Text('Start')),
          '/profile': (_) => buildProfileScreen(),
        },
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openLogoutDialog(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Log Out'));
    await tester.tap(find.text('Log Out'));
    await tester.pumpAndSettle();
    expect(find.text('Are you sure you want to log out?'), findsOneWidget);
  }

  group('UserProfileScreen Widget Tests', () {
    testWidgets('Renders current user name and email', (
      WidgetTester tester,
    ) async {
      await pumpProfileScreen(tester, user: testUser);

      expect(find.text(testUser.name), findsOneWidget);
      expect(find.text(testUser.email), findsOneWidget);
    });

    testWidgets('Renders fallback view when session is null', (
      WidgetTester tester,
    ) async {
      await pumpProfileScreen(tester);

      expect(find.text('No active user session found.'), findsOneWidget);
      expect(find.text('Return to Start'), findsOneWidget);
    });

    testWidgets('Calls logout and navigates to root on Log Out tap', (
      WidgetTester tester,
    ) async {
      when(() => mockAuthRepository.logout()).thenAnswer((_) async {});

      await pumpProfileScreen(tester, user: testUser);
      await openLogoutDialog(tester);

      await tester.tap(find.widgetWithText(TextButton, 'Log Out'));
      await tester.pumpAndSettle();

      verify(() => mockAuthRepository.logout()).called(1);
      verify(() => mockMqttService.disconnect(clearReading: true)).called(1);
      verify(() => mockRoutineRepository.clearCache()).called(1);
      expect(find.text('Start'), findsOneWidget);
    });

    testWidgets('Shows SnackBar and stays on profile when logout fails', (
      WidgetTester tester,
    ) async {
      when(() => mockAuthRepository.logout()).thenThrow(Exception('boom'));

      await pumpProfileScreen(tester, user: testUser);
      await openLogoutDialog(tester);

      await tester.tap(find.widgetWithText(TextButton, 'Log Out'));
      await tester.pumpAndSettle();

      expect(find.text('Failed to log out. Please try again.'), findsOneWidget);
      expect(find.text(testUser.name), findsOneWidget);
      verifyNever(
        () => mockMqttService.disconnect(
          clearReading: any(named: 'clearReading'),
        ),
      );
      verifyNever(() => mockRoutineRepository.clearCache());
    });

    testWidgets('Does not log out when confirmation dialog is cancelled', (
      WidgetTester tester,
    ) async {
      await pumpProfileScreen(tester, user: testUser);
      await openLogoutDialog(tester);

      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Are you sure you want to log out?'), findsNothing);
      verifyNever(
        () => mockMqttService.disconnect(
          clearReading: any(named: 'clearReading'),
        ),
      );
      verifyNever(() => mockAuthRepository.logout());
      verifyNever(() => mockRoutineRepository.clearCache());
    });

    testWidgets('Shows loading indicator while profile future is pending', (
      WidgetTester tester,
    ) async {
      final completer = Completer<User?>();
      when(() => mockAuthRepository.getCurrentUser())
          .thenAnswer((_) => completer.future);

      await tester.pumpWidget(MaterialApp(home: buildProfileScreen()));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete(testUser);
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text(testUser.name), findsOneWidget);
    });

    testWidgets('Shows error view on profile load failure and retries', (
      WidgetTester tester,
    ) async {
      var attempts = 0;
      when(() => mockAuthRepository.getCurrentUser()).thenAnswer((_) async {
        attempts++;
        if (attempts == 1) {
          throw const ApiException('Failed to load profile.');
        }
        return testUser;
      });

      await tester.pumpWidget(MaterialApp(home: buildProfileScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Failed to load profile.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text(testUser.name), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
    });

    testWidgets('Renders 3-way theme selector and persists selection', (
      WidgetTester tester,
    ) async {
      await pumpProfileScreen(tester, user: testUser);

      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('System'), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      verify(() => mockThemeRepository.setThemeMode(AppThemeMode.dark))
          .called(1);

      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      verify(() => mockThemeRepository.setThemeMode(AppThemeMode.light))
          .called(1);
    });
  });
}
