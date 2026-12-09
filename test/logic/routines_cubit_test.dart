import 'dart:async';

import 'package:flutter_app/domain/exceptions/api_exception.dart';
import 'package:flutter_app/domain/models/routine.dart';
import 'package:flutter_app/logic/routines/routines_cubit.dart';
import 'package:flutter_app/logic/routines/routines_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/cubit_test_helper.dart';
import '../helpers/mocks.dart';

void main() {
  late MockRoutineRepository mockRepository;
  late RoutinesCubit cubit;

  const secondRoutine = Routine(
    id: '2',
    time: '08:30 AM',
    title: 'Second Routine',
    subtitle: 'Desk Light ON',
    icon: 'device_hub',
  );

  setUpAll(() {
    registerFallbackValue(FakeRoutine());
  });

  setUp(() {
    mockRepository = MockRoutineRepository();
    cubit = RoutinesCubit(routineRepository: mockRepository);
  });

  tearDown(() async {
    await cubit.close();
  });

  group('RoutinesCubit - loading & concurrency', () {
    test('initial state is RoutinesInitial', () {
      expect(cubit.state, const RoutinesInitial());
    });

    test('loadRoutines emits RoutinesLoading then RoutinesLoaded', () async {
      when(() => mockRepository.getAllRoutines())
          .thenAnswer((_) async => const [testRoutine]);

      final states = await collectStates(cubit, cubit.loadRoutines);

      expect(states, const [
        RoutinesLoading(),
        RoutinesLoaded(routines: [testRoutine]),
      ]);
    });

    test(
      'loadRoutines maps ApiException and generic error to RoutinesError',
      () async {
        when(() => mockRepository.getAllRoutines())
            .thenThrow(const ApiException('Server down', statusCode: 500));

        final apiStates = await collectStates(cubit, cubit.loadRoutines);
        expect(apiStates, const [
          RoutinesLoading(),
          RoutinesError('Server down'),
        ]);

        when(() => mockRepository.getAllRoutines())
            .thenThrow(Exception('unexpected'));

        final genericStates = await collectStates(cubit, cubit.loadRoutines);
        expect(genericStates, const [
          RoutinesLoading(),
          RoutinesError('Failed to load routines. Please try again.'),
        ]);
      },
    );

    test(
      'ignores stale out-of-order loadRoutines when newer load runs',
      () async {
        final slowLoad = Completer<List<Routine>>();
        final fastLoad = Completer<List<Routine>>();
        var callCount = 0;

        when(() => mockRepository.getAllRoutines()).thenAnswer((_) {
          callCount++;
          return callCount == 1 ? slowLoad.future : fastLoad.future;
        });

        final firstFuture = cubit.loadRoutines();
        final secondFuture = cubit.loadRoutines();

        fastLoad.complete(const [secondRoutine]);
        await secondFuture;

        slowLoad.complete(const [testRoutine]);
        await firstFuture;

        expect(cubit.state, const RoutinesLoaded(routines: [secondRoutine]));
      },
    );

    test(
      'ignores slow in-flight loadRoutines completing after mutations',
      () async {
        final slowAddLoad = Completer<List<Routine>>();
        final slowUpdateLoad = Completer<List<Routine>>();
        final slowDeleteLoad = Completer<List<Routine>>();
        var loadCount = 0;

        when(() => mockRepository.getAllRoutines()).thenAnswer((_) {
          loadCount++;
          return switch (loadCount) {
            1 => slowAddLoad.future,
            2 => slowUpdateLoad.future,
            _ => slowDeleteLoad.future,
          };
        });
        when(() => mockRepository.addRoutine(any())).thenAnswer(
          (invocation) async =>
              invocation.positionalArguments.single as Routine,
        );
        when(() => mockRepository.updateRoutine(any())).thenAnswer(
          (invocation) async =>
              invocation.positionalArguments.single as Routine,
        );
        when(() => mockRepository.deleteRoutine(any()))
            .thenAnswer((_) async {});

        final addLoadFuture = cubit.loadRoutines();
        await cubit.addRoutine(secondRoutine);
        slowAddLoad.complete(const [testRoutine]);
        await addLoadFuture;
        expect(cubit.state, const RoutinesLoaded(routines: [secondRoutine]));

        final updated = secondRoutine.copyWith(isActive: false);
        final updateLoadFuture = cubit.loadRoutines();
        await cubit.updateRoutine(updated);
        slowUpdateLoad.complete(const [testRoutine]);
        await updateLoadFuture;
        expect(cubit.state, RoutinesLoaded(routines: [updated]));

        final deleteLoadFuture = cubit.loadRoutines();
        await cubit.deleteRoutine(secondRoutine.id);
        slowDeleteLoad.complete(const [testRoutine]);
        await deleteLoadFuture;
        expect(cubit.state, const RoutinesLoaded(routines: []));
      },
    );

    test('loadRoutines and refresh do nothing after close', () async {
      await cubit.close();

      await cubit.loadRoutines();
      await cubit.refresh();

      verifyNever(() => mockRepository.getAllRoutines());
    });

    test(
      'refresh skips RoutinesLoading when already loaded and recovers',
      () async {
        var attempts = 0;
        when(() => mockRepository.getAllRoutines()).thenAnswer((_) async {
          attempts++;
          return switch (attempts) {
            1 => const [testRoutine],
            2 => throw const ApiException('Server down', statusCode: 500),
            _ => const [secondRoutine],
          };
        });

        await cubit.loadRoutines();

        final failStates = await collectStates(cubit, cubit.refresh);
        expect(failStates, const [RoutinesError('Server down')]);

        final recoverStates = await collectStates(cubit, cubit.refresh);
        expect(recoverStates, const [
          RoutinesLoading(),
          RoutinesLoaded(routines: [secondRoutine]),
        ]);
      },
    );
  });

  group('RoutinesCubit - mutations', () {
    test(
      'stores canonical Routine returned by repository on CRUD mutations',
      () async {
        const localDraft = Routine(
          id: 'local_temp_1',
          time: '07:00 AM',
          title: 'Morning',
          subtitle: 'Lights ON',
          icon: 'wb_sunny',
        );
        const serverCreated = Routine(
          id: '99',
          time: '07:00 AM',
          title: 'Morning',
          subtitle: 'Lights ON',
          icon: 'wb_sunny',
        );
        final serverUpdated = serverCreated.copyWith(
          title: 'Morning (Synced)',
          isActive: false,
        );

        when(() => mockRepository.getAllRoutines()).thenAnswer((_) async => []);
        when(() => mockRepository.addRoutine(localDraft))
            .thenAnswer((_) async => serverCreated);
        when(() => mockRepository.updateRoutine(any()))
            .thenAnswer((_) async => serverUpdated);
        when(() => mockRepository.deleteRoutine('99')).thenAnswer((_) async {});

        await cubit.loadRoutines();

        await cubit.addRoutine(localDraft);
        expect(cubit.state, const RoutinesLoaded(routines: [serverCreated]));

        await cubit.toggleRoutine(serverCreated, false);
        expect(cubit.state, RoutinesLoaded(routines: [serverUpdated]));

        await cubit.deleteRoutine('99');
        expect(cubit.state, const RoutinesLoaded(routines: []));
      },
    );

    test(
      'guards concurrent mutations and increments actionErrorId on error',
      () async {
        final addCompleter = Completer<Routine>();
        when(() => mockRepository.getAllRoutines())
            .thenAnswer((_) async => const [testRoutine]);
        when(() => mockRepository.addRoutine(any()))
            .thenAnswer((_) => addCompleter.future);
        when(() => mockRepository.deleteRoutine(any()))
            .thenAnswer((_) async {});

        await cubit.loadRoutines();

        final firstStates = await collectStates(cubit, () async {
          final first = cubit.addRoutine(secondRoutine);
          await cubit.deleteRoutine(testRoutine.id);
          verifyNever(() => mockRepository.deleteRoutine(any()));
          addCompleter.completeError(const ApiException('Network failure'));
          await first;
        });

        expect(firstStates, const [
          RoutinesLoaded(routines: [testRoutine], isMutating: true),
          RoutinesLoaded(
            routines: [testRoutine],
            actionError: 'Network failure',
            actionErrorId: 1,
          ),
        ]);

        when(() => mockRepository.addRoutine(any()))
            .thenThrow(const ApiException('Network failure'));

        final secondStates = await collectStates(
          cubit,
          () => cubit.addRoutine(secondRoutine),
        );

        expect(secondStates, const [
          RoutinesLoaded(routines: [testRoutine], isMutating: true),
          RoutinesLoaded(
            routines: [testRoutine],
            actionError: 'Network failure',
            actionErrorId: 2,
          ),
        ]);
      },
    );
  });
}
