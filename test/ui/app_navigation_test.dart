import 'package:flutter_app/di/service_locator.dart';
import 'package:flutter_app/domain/models/routine.dart';
import 'package:flutter_app/domain/repositories/i_routine_repository.dart';
import 'package:flutter_app/domain/repositories/i_user_repository.dart';
import 'package:flutter_app/domain/services/i_connectivity_service.dart';
import 'package:flutter_app/domain/services/i_mqtt_service.dart';
import 'package:flutter_app/logic/auth/auth_cubit.dart';
import 'package:flutter_app/main.dart';
import 'package:flutter_app/ui/screens/login_screen.dart';
import 'package:flutter_app/ui/screens/registration_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/mocks.dart';

void main() {
  late MockAuthRepository mockAuthRepository;
  late MockRoutineRepository mockRoutineRepository;
  late MockConnectivityService mockConnectivityService;
  late MockMqttService mockMqttService;

  setUp(() async {
    await sl.reset();
    mockAuthRepository = MockAuthRepository();
    mockRoutineRepository = MockRoutineRepository();
    mockConnectivityService = MockConnectivityService();
    mockMqttService = MockMqttService();

    when(() => mockConnectivityService.hasConnection())
        .thenAnswer((_) async => true);
    when(() => mockConnectivityService.onConnectivityChanged)
        .thenAnswer((_) => const Stream<bool>.empty());
    stubMockMqttService(mockMqttService);

    sl
      ..registerSingleton<IUserRepository>(mockAuthRepository)
      ..registerSingleton<IRoutineRepository>(mockRoutineRepository)
      ..registerSingleton<IConnectivityService>(mockConnectivityService)
      ..registerSingleton<IMqttService>(mockMqttService);
  });

  tearDown(() async {
    await sl.reset();
  });

  group('Navigation Tests', () {
    testWidgets('Navigates from Login to Register and back', (
      WidgetTester tester,
    ) async {
      AuthCubit createAuthCubit(BuildContext _) => AuthCubit(
        userRepository: mockAuthRepository,
        connectivityService: mockConnectivityService,
      );

      await tester.pumpWidget(
        MaterialApp(
          initialRoute: '/login',
          routes: {
            '/login': (_) => BlocProvider<AuthCubit>(
              create: createAuthCubit,
              child: const LoginScreen(),
            ),
            '/register': (_) => BlocProvider<AuthCubit>(
              create: createAuthCubit,
              child: const RegistrationScreen(),
            ),
          },
        ),
      );

      expect(find.text("Don't have an account? Register"), findsOneWidget);

      await tester.tap(find.text("Don't have an account? Register"));
      await tester.pumpAndSettle();

      expect(find.text('Already have an account? Login'), findsOneWidget);

      await tester.tap(find.text('Already have an account? Login'));
      await tester.pumpAndSettle();

      expect(find.text("Don't have an account? Register"), findsOneWidget);
      expect(find.byType(RegistrationScreen), findsNothing);
      expect(
        Navigator.canPop(tester.element(find.byType(LoginScreen))),
        isFalse,
      );
    });

    testWidgets(
      'Replaces auth routes from StartingScreen and pops back to start',
      (WidgetTester tester) async {
        await tester.pumpWidget(const SmartSyncApp(initialRoute: '/'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Login'));
        await tester.pumpAndSettle();
        expect(find.byType(LoginScreen), findsOneWidget);

        await tester.tap(find.text("Don't have an account? Register"));
        await tester.pumpAndSettle();
        expect(find.byType(RegistrationScreen), findsOneWidget);
        expect(find.byType(LoginScreen), findsNothing);

        await tester.tap(find.text('Already have an account? Login'));
        await tester.pumpAndSettle();
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.byType(RegistrationScreen), findsNothing);

        tester.state<NavigatorState>(find.byType(Navigator)).pop();
        await tester.pumpAndSettle();

        expect(find.text('Smart Sync Hub'), findsOneWidget);
        expect(find.byType(LoginScreen), findsNothing);
      },
    );
  });

  group('SmartSyncApp Initial Route Tests', () {
    testWidgets('Renders StartingScreen when initialRoute is root', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const SmartSyncApp(initialRoute: '/'));
      await tester.pumpAndSettle();

      expect(find.text('Smart Sync Hub'), findsOneWidget);
      expect(find.text('Login'), findsOneWidget);
      expect(find.text('Register'), findsOneWidget);
    });

    testWidgets('Renders HomeScreen when initialRoute is dashboard', (
      WidgetTester tester,
    ) async {
      when(() => mockRoutineRepository.getAllRoutines()).thenAnswer(
        (_) async => const [
          Routine(
            id: '1',
            time: '07:00 AM',
            title: 'Morning Wakeup',
            subtitle: 'Lights ON',
            icon: 'wb_sunny',
          ),
        ],
      );

      await tester.pumpWidget(const SmartSyncApp(initialRoute: '/dashboard'));
      await tester.pumpAndSettle();

      expect(find.text('My IoT Routines'), findsOneWidget);
      expect(find.text('07:00 AM - Morning Wakeup'), findsOneWidget);
      verify(() => mockRoutineRepository.getAllRoutines()).called(1);
    });

    testWidgets(
      'Renders HomeScreen with offline warning on offline auto-login',
      (WidgetTester tester) async {
        when(() => mockConnectivityService.hasConnection())
            .thenAnswer((_) async => false);
        when(() => mockRoutineRepository.getAllRoutines()).thenAnswer(
          (_) async => const [
            Routine(
              id: '1',
              time: '07:00 AM',
              title: 'Morning Wakeup',
              subtitle: 'Lights ON',
              icon: 'wb_sunny',
            ),
          ],
        );

        await tester.pumpWidget(const SmartSyncApp(initialRoute: '/dashboard'));
        await tester.pumpAndSettle();

        expect(
          find.text('No internet connection — limited offline mode'),
          findsOneWidget,
        );
        expect(find.text('07:00 AM - Morning Wakeup'), findsOneWidget);
        verifyNever(() => mockMqttService.connect());
      },
    );
  });
}
