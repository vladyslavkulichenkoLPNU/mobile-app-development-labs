import 'dart:async';

import 'package:flutter_app/domain/exceptions/api_exception.dart';
import 'package:flutter_app/logic/auth/auth_cubit.dart';
import 'package:flutter_app/logic/auth/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/cubit_test_helper.dart';
import '../helpers/mocks.dart';

void main() {
  late MockAuthRepository mockUserRepository;
  late MockConnectivityService mockConnectivityService;
  late AuthCubit cubit;

  setUp(() {
    mockUserRepository = MockAuthRepository();
    mockConnectivityService = MockConnectivityService();
    when(() => mockConnectivityService.hasConnection())
        .thenAnswer((_) async => true);
    cubit = AuthCubit(
      userRepository: mockUserRepository,
      connectivityService: mockConnectivityService,
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  group('AuthCubit', () {
    test('initial state is AuthInitial', () {
      expect(cubit.state, const AuthInitial());
    });

    group('login', () {
      test(
        'emits AuthLoading then AuthSuccess when online and valid',
        () async {
          when(() => mockUserRepository.login('user@example.com', '1234'))
              .thenAnswer((_) async => true);

          final states = await collectStates(
            cubit,
            () => cubit.login(email: '  user@example.com  ', password: '1234'),
          );

          expect(states, const [AuthLoading(), AuthSuccess()]);
          verify(() => mockUserRepository.login('user@example.com', '1234'))
              .called(1);
        },
      );

      test(
        'emits AuthLoading then AuthFailure when credentials invalid',
        () async {
          when(() => mockUserRepository.login('user@example.com', 'wrong'))
              .thenAnswer((_) async => false);

          final states = await collectStates(
            cubit,
            () => cubit.login(email: 'user@example.com', password: 'wrong'),
          );

          expect(states, const [
            AuthLoading(),
            AuthFailure('Invalid email or password.'),
          ]);
        },
      );

      test('emits AuthLoading then AuthOffline when offline', () async {
        when(() => mockConnectivityService.hasConnection())
            .thenAnswer((_) async => false);

        final states = await collectStates(
          cubit,
          () => cubit.login(email: 'user@example.com', password: '1234'),
        );

        expect(states, const [
          AuthLoading(),
          AuthOffline('No internet connection. Please connect to log in.'),
        ]);
        verifyNever(() => mockUserRepository.login(any(), any()));
      });

      test('maps ApiException and generic errors to AuthFailure', () async {
        when(() => mockUserRepository.login(any(), any()))
            .thenThrow(const ApiException('Service unavailable.'));

        final apiStates = await collectStates(
          cubit,
          () => cubit.login(email: 'user@example.com', password: '1234'),
        );

        expect(apiStates, const [
          AuthLoading(),
          AuthFailure('Service unavailable.'),
        ]);

        when(() => mockUserRepository.login(any(), any()))
            .thenThrow(Exception('unexpected'));

        final genericStates = await collectStates(
          cubit,
          () => cubit.login(email: 'user@example.com', password: '1234'),
        );

        expect(genericStates, const [
          AuthLoading(),
          AuthFailure('Login failed. Please try again.'),
        ]);
      });

      test('ignores overlapping login calls while AuthLoading', () async {
        final completer = Completer<bool>();
        when(() => mockUserRepository.login(any(), any()))
            .thenAnswer((_) => completer.future);

        final statesFuture = collectStates(cubit, () async {
          final first = cubit.login(email: 'a@b.com', password: '1');
          final second = cubit.login(email: 'a@b.com', password: '1');
          completer.complete(true);
          await Future.wait([first, second]);
        });

        expect(await statesFuture, const [AuthLoading(), AuthSuccess()]);
        verify(() => mockUserRepository.login('a@b.com', '1')).called(1);
      });
    });

    group('register', () {
      test(
        'emits AuthLoading then AuthSuccess when registration succeeds',
        () async {
          when(
            () => mockUserRepository.register(
              'Jane Doe',
              'jane@example.com',
              'password123',
            ),
          ).thenAnswer((_) async => true);

          final states = await collectStates(
            cubit,
            () => cubit.register(
              name: '  Jane Doe  ',
              email: '  jane@example.com ',
              password: 'password123',
            ),
          );

          expect(states, const [AuthLoading(), AuthSuccess()]);
          verify(
            () => mockUserRepository.register(
              'Jane Doe',
              'jane@example.com',
              'password123',
            ),
          ).called(1);
        },
      );

      test('emits AuthLoading then AuthFailure on duplicate email', () async {
        when(() => mockUserRepository.register(any(), any(), any()))
            .thenAnswer((_) async => false);

        final states = await collectStates(
          cubit,
          () => cubit.register(
            name: 'Jane Doe',
            email: 'jane@example.com',
            password: 'password123',
          ),
        );

        expect(states, const [
          AuthLoading(),
          AuthFailure('User with this email already exists.'),
        ]);
      });

      test('maps ApiException and generic errors to AuthFailure', () async {
        when(() => mockUserRepository.register(any(), any(), any()))
            .thenThrow(const ApiException('Server error.'));

        final apiStates = await collectStates(
          cubit,
          () => cubit.register(
            name: 'Jane Doe',
            email: 'jane@example.com',
            password: 'password123',
          ),
        );

        expect(apiStates, const [AuthLoading(), AuthFailure('Server error.')]);

        when(() => mockUserRepository.register(any(), any(), any()))
            .thenThrow(StateError('boom'));

        final genericStates = await collectStates(
          cubit,
          () => cubit.register(
            name: 'Jane Doe',
            email: 'jane@example.com',
            password: 'password123',
          ),
        );

        expect(genericStates, const [
          AuthLoading(),
          AuthFailure('Registration failed. Please try again.'),
        ]);
      });

      test('ignores overlapping register calls while AuthLoading', () async {
        final completer = Completer<bool>();
        when(() => mockUserRepository.register(any(), any(), any()))
            .thenAnswer((_) => completer.future);

        final states = await collectStates(cubit, () async {
          final first = cubit.register(
            name: 'Jane',
            email: 'jane@example.com',
            password: 'password123',
          );
          final second = cubit.register(
            name: 'Jane',
            email: 'jane@example.com',
            password: 'password123',
          );
          completer.complete(true);
          await Future.wait([first, second]);
        });

        expect(states, const [AuthLoading(), AuthSuccess()]);
        verify(() => mockUserRepository.register(any(), any(), any()))
            .called(1);
      });
    });
  });
}
