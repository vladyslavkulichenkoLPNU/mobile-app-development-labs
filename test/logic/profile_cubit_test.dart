import 'dart:async';

import 'package:flutter_app/domain/exceptions/api_exception.dart';
import 'package:flutter_app/domain/models/user.dart';
import 'package:flutter_app/logic/profile/profile_cubit.dart';
import 'package:flutter_app/logic/profile/profile_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/cubit_test_helper.dart';
import '../helpers/mocks.dart';

void main() {
  late MockAuthRepository mockUserRepository;
  late MockRoutineRepository mockRoutineRepository;
  late MockMqttService mockMqttService;
  late ProfileCubit cubit;

  setUp(() {
    mockUserRepository = MockAuthRepository();
    mockRoutineRepository = MockRoutineRepository();
    mockMqttService = MockMqttService();
    stubMockMqttService(mockMqttService);
    when(() => mockRoutineRepository.clearCache()).thenAnswer((_) async {});
    cubit = ProfileCubit(
      userRepository: mockUserRepository,
      routineRepository: mockRoutineRepository,
      mqttService: mockMqttService,
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  group('ProfileCubit', () {
    test('initial state is ProfileInitial', () {
      expect(cubit.state, const ProfileInitial());
    });

    group('loadProfile', () {
      test(
        'emits ProfileLoading then ProfileLoaded when user exists',
        () async {
          when(() => mockUserRepository.getCurrentUser())
              .thenAnswer((_) async => testUser);

          final states = await collectStates(cubit, cubit.loadProfile);

          expect(states, const [
            ProfileLoading(),
            ProfileLoaded(user: testUser),
          ]);
        },
      );

      test(
        'emits ProfileLoading then ProfileEmpty when user is null',
        () async {
          when(() => mockUserRepository.getCurrentUser())
              .thenAnswer((_) async => null);

          final states = await collectStates(cubit, cubit.loadProfile);

          expect(states, const [ProfileLoading(), ProfileEmpty()]);
        },
      );

      test('maps ApiException and generic error to ProfileError', () async {
        when(() => mockUserRepository.getCurrentUser())
            .thenThrow(const ApiException('Storage failure.'));

        final apiStates = await collectStates(cubit, cubit.loadProfile);

        expect(apiStates, const [
          ProfileLoading(),
          ProfileError('Storage failure.'),
        ]);

        when(() => mockUserRepository.getCurrentUser())
            .thenThrow(Exception('unexpected'));

        final genericStates = await collectStates(cubit, cubit.loadProfile);

        expect(genericStates, const [
          ProfileLoading(),
          ProfileError('Failed to load profile. Please try again.'),
        ]);
      });

      test(
        'ignores overlapping loadProfile calls while ProfileLoading',
        () async {
          final completer = Completer<User?>();
          when(() => mockUserRepository.getCurrentUser())
              .thenAnswer((_) => completer.future);

          final states = await collectStates(cubit, () async {
            final first = cubit.loadProfile();
            final second = cubit.loadProfile();
            completer.complete(testUser);
            await Future.wait([first, second]);
          });

          expect(states, const [
            ProfileLoading(),
            ProfileLoaded(user: testUser),
          ]);
          verify(() => mockUserRepository.getCurrentUser()).called(1);
        },
      );
    });

    group('logout', () {
      test(
        'clears session, disconnects MQTT, clears cache, and emits logged out',
        () async {
          when(() => mockUserRepository.getCurrentUser())
              .thenAnswer((_) async => testUser);
          when(() => mockUserRepository.logout()).thenAnswer((_) async {});
          await cubit.loadProfile();

          final states = await collectStates(cubit, cubit.logout);

          expect(states, const [
            ProfileLoaded(user: testUser, isLoggingOut: true),
            ProfileLoggedOut(),
          ]);
          verifyInOrder([
            () => mockUserRepository.logout(),
            () => mockMqttService.disconnect(clearReading: true),
            () => mockRoutineRepository.clearCache(),
          ]);
        },
      );

      test(
        'still logs out when clearing routine cache fails',
        () async {
          when(() => mockUserRepository.getCurrentUser())
              .thenAnswer((_) async => testUser);
          when(() => mockUserRepository.logout()).thenAnswer((_) async {});
          when(() => mockRoutineRepository.clearCache())
              .thenThrow(Exception('cache error'));
          await cubit.loadProfile();

          final states = await collectStates(cubit, cubit.logout);

          expect(states, const [
            ProfileLoaded(user: testUser, isLoggingOut: true),
            ProfileLoggedOut(),
          ]);
          verify(() => mockMqttService.disconnect(clearReading: true))
              .called(1);
        },
      );

      test(
        'emits ProfileLoaded with actionError when logout throws',
        () async {
          when(() => mockUserRepository.getCurrentUser())
              .thenAnswer((_) async => testUser);
          when(() => mockUserRepository.logout()).thenThrow(Exception('boom'));
          await cubit.loadProfile();

          final genericStates = await collectStates(cubit, cubit.logout);

          expect(genericStates, const [
            ProfileLoaded(user: testUser, isLoggingOut: true),
            ProfileLoaded(
              user: testUser,
              actionError: 'Failed to log out. Please try again.',
              actionErrorId: 1,
            ),
          ]);
          verifyNever(
            () => mockMqttService.disconnect(
              clearReading: any(named: 'clearReading'),
            ),
          );
          verifyNever(() => mockRoutineRepository.clearCache());

          when(() => mockUserRepository.logout())
              .thenThrow(const ApiException('Session locked.'));

          final apiStates = await collectStates(cubit, cubit.logout);

          expect(apiStates, const [
            ProfileLoaded(user: testUser, isLoggingOut: true),
            ProfileLoaded(
              user: testUser,
              actionError: 'Session locked.',
              actionErrorId: 2,
            ),
          ]);
        },
      );

      test(
        'does nothing when not ProfileLoaded or already logging out',
        () async {
          final initialStates = await collectStates(cubit, cubit.logout);
          expect(initialStates, isEmpty);
          verifyNever(
            () => mockMqttService.disconnect(
              clearReading: any(named: 'clearReading'),
            ),
          );

          final completer = Completer<void>();
          when(() => mockUserRepository.getCurrentUser())
              .thenAnswer((_) async => testUser);
          when(() => mockUserRepository.logout())
              .thenAnswer((_) => completer.future);
          await cubit.loadProfile();

          final logoutStates = await collectStates(cubit, () async {
            final first = cubit.logout();
            final second = cubit.logout();
            completer.complete();
            await Future.wait([first, second]);
          });

          expect(logoutStates, const [
            ProfileLoaded(user: testUser, isLoggingOut: true),
            ProfileLoggedOut(),
          ]);
          verify(() => mockUserRepository.logout()).called(1);
        },
      );
    });
  });
}
