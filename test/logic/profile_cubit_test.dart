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
  late MockMqttService mockMqttService;
  late ProfileCubit cubit;

  setUp(() {
    mockUserRepository = MockAuthRepository();
    mockMqttService = MockMqttService();
    stubMockMqttService(mockMqttService);
    cubit = ProfileCubit(
      userRepository: mockUserRepository,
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
        'disconnects MQTT, clears session, and emits ProfileLoggedOut',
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
          verify(() => mockMqttService.disconnect()).called(1);
          verify(() => mockUserRepository.logout()).called(1);
        },
      );

      test('restores ProfileLoaded when logout throws', () async {
        when(() => mockUserRepository.getCurrentUser())
            .thenAnswer((_) async => testUser);
        when(() => mockUserRepository.logout()).thenThrow(Exception('boom'));
        await cubit.loadProfile();

        final states = await collectStates(cubit, cubit.logout);

        expect(states, const [
          ProfileLoaded(user: testUser, isLoggingOut: true),
          ProfileLoaded(user: testUser),
        ]);
      });

      test(
        'does nothing when not ProfileLoaded or already logging out',
        () async {
          final initialStates = await collectStates(cubit, cubit.logout);
          expect(initialStates, isEmpty);
          verifyNever(() => mockMqttService.disconnect());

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
