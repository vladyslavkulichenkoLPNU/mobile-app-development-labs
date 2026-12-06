import 'dart:async';

import 'package:flutter_app/domain/exceptions/api_exception.dart';
import 'package:flutter_app/domain/models/routine.dart';
import 'package:flutter_app/ui/controllers/routines_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/mocks.dart';

void main() {
  late MockRoutineRepository mockRepository;
  late RoutinesController controller;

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
    controller = RoutinesController(routineRepository: mockRepository);
  });

  group('RoutinesController - loading & concurrency', () {
    test('routinesFuture initializes safely to an empty list', () async {
      expect(controller.routines, isEmpty);
      expect(await controller.routinesFuture, isEmpty);
      controller.dispose();
    });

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

        final firstFuture = controller.loadRoutines();
        final secondFuture = controller.loadRoutines();

        fastLoad.complete(const [secondRoutine]);
        expect(await secondFuture, hasLength(1));

        slowLoad.complete(const [testRoutine]);
        final resolvedFirst = await firstFuture;

        expect(resolvedFirst, hasLength(1));
        expect(resolvedFirst.single.id, secondRoutine.id);
        expect(controller.routines.single.id, secondRoutine.id);
        expect((await controller.routinesFuture).single.id, secondRoutine.id);
        controller.dispose();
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

        final addLoadFuture = controller.loadRoutines();
        await controller.addRoutine(secondRoutine);
        slowAddLoad.complete(const [testRoutine]);
        await addLoadFuture;

        expect(controller.routines.single.id, secondRoutine.id);
        expect((await controller.routinesFuture).single.id, secondRoutine.id);

        final updated = secondRoutine.copyWith(isActive: false);
        final updateLoadFuture = controller.loadRoutines();
        await controller.updateRoutine(updated);
        slowUpdateLoad.complete(const [testRoutine]);
        await updateLoadFuture;

        expect(controller.routines.single.isActive, isFalse);
        expect((await controller.routinesFuture).single.isActive, isFalse);

        final deleteLoadFuture = controller.loadRoutines();
        await controller.deleteRoutine(secondRoutine.id);
        slowDeleteLoad.complete(const [testRoutine]);
        await deleteLoadFuture;

        expect(controller.routines, isEmpty);
        expect(await controller.routinesFuture, isEmpty);
        controller.dispose();
      },
    );

    test('loadRoutines and refresh do nothing after dispose', () async {
      controller.dispose();

      await controller.loadRoutines();
      await controller.refresh();

      verifyNever(() => mockRepository.getAllRoutines());
    });

    test(
      'refresh swallows error for caller while FutureBuilder sees failure',
      () async {
        var attempts = 0;
        when(() => mockRepository.getAllRoutines()).thenAnswer((_) async {
          attempts++;
          if (attempts == 1) {
            throw const ApiException('Server down', statusCode: 500);
          }
          return const [testRoutine];
        });

        await expectLater(controller.refresh(), completes);
        await expectLater(
          controller.routinesFuture,
          throwsA(isA<ApiException>()),
        );

        await controller.refresh();
        expect((await controller.routinesFuture).single.id, testRoutine.id);
        expect(controller.routines.single.id, testRoutine.id);
        controller.dispose();
      },
    );
  });

  group('RoutinesController - mutations', () {
    test(
      'stores canonical Routine returned by repository on add and update',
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

        when(() => mockRepository.addRoutine(localDraft))
            .thenAnswer((_) async => serverCreated);
        when(() => mockRepository.updateRoutine(any()))
            .thenAnswer((_) async => serverUpdated);

        await controller.addRoutine(localDraft);
        expect(controller.routines, [serverCreated]);
        expect(await controller.routinesFuture, [serverCreated]);

        await controller.updateRoutine(serverCreated.copyWith(isActive: false));
        expect(controller.routines, [serverUpdated]);
        expect(await controller.routinesFuture, [serverUpdated]);
        controller.dispose();
      },
    );

    test(
      'guards concurrent mutations and resets isMutating on failure',
      () async {
        final addCompleter = Completer<Routine>();
        when(() => mockRepository.addRoutine(any()))
            .thenAnswer((_) => addCompleter.future);
        when(() => mockRepository.deleteRoutine(any()))
            .thenAnswer((_) async {});

        final firstMutation = controller.addRoutine(testRoutine);
        expect(controller.isMutating, isTrue);

        await controller.deleteRoutine(testRoutine.id);
        verifyNever(() => mockRepository.deleteRoutine(any()));

        addCompleter.completeError(const ApiException('Network failure'));
        await expectLater(firstMutation, throwsA(isA<ApiException>()));

        expect(controller.isMutating, isFalse);
        expect(controller.routines, isEmpty);
        controller.dispose();
      },
    );
  });
}
