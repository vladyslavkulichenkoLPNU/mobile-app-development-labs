import 'package:flutter_app/domain/exceptions/api_exception.dart';
import 'package:flutter_app/domain/models/routine.dart';
import 'package:flutter_app/domain/repositories/i_routine_repository.dart';
import 'package:flutter_app/logic/routines/routines_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RoutinesCubit extends Cubit<RoutinesState> {
  final IRoutineRepository _routineRepository;

  int _stateVersion = 0;
  int _errorId = 0;
  bool _isMutating = false;

  RoutinesCubit({required this._routineRepository})
    : super(const RoutinesInitial());

  List<Routine> get _currentRoutines {
    return switch (state) {
      RoutinesLoaded(:final routines) => routines,
      _ => const <Routine>[],
    };
  }

  Future<void> loadRoutines({bool showLoading = true}) async {
    if (isClosed) return;

    final requestVersion = ++_stateVersion;
    if (showLoading || state is! RoutinesLoaded) {
      emit(const RoutinesLoading());
    }

    try {
      final fetched = await _routineRepository.getAllRoutines();
      if (isClosed || requestVersion != _stateVersion) return;

      emit(
        RoutinesLoaded(
          routines: List<Routine>.unmodifiable(fetched),
          isMutating: _isMutating,
        ),
      );
    } catch (error) {
      if (isClosed || requestVersion != _stateVersion) return;
      final message = error is ApiException
          ? error.message
          : 'Failed to load routines. Please try again.';
      emit(RoutinesError(message));
    }
  }

  Future<void> refresh() => loadRoutines(showLoading: false);

  Future<void> toggleRoutine(Routine routine, bool isActive) {
    return updateRoutine(routine.copyWith(isActive: isActive));
  }

  Future<void> addRoutine(Routine routine) {
    return _runMutation(() async {
      final created = await _routineRepository.addRoutine(routine);
      return [..._currentRoutines, created];
    });
  }

  Future<void> updateRoutine(Routine updated) {
    return _runMutation(() async {
      final saved = await _routineRepository.updateRoutine(updated);
      final next = List<Routine>.of(_currentRoutines);
      final index = next.indexWhere(
        (item) => item.id == updated.id || item.id == saved.id,
      );
      if (index != -1) {
        next[index] = saved;
      }
      return next;
    });
  }

  Future<void> deleteRoutine(String id) {
    return _runMutation(() async {
      await _routineRepository.deleteRoutine(id);
      return _currentRoutines.where((item) => item.id != id).toList();
    });
  }

  Future<void> _runMutation(Future<List<Routine>> Function() action) async {
    if (_isMutating || isClosed) return;

    _isMutating = true;
    if (state is RoutinesLoaded) {
      emit(RoutinesLoaded(routines: _currentRoutines, isMutating: true));
    }

    try {
      final next = await action();
      if (isClosed) return;

      _stateVersion++;
      _isMutating = false;
      emit(RoutinesLoaded(routines: List<Routine>.unmodifiable(next)));
    } catch (error) {
      if (isClosed) return;

      _isMutating = false;
      final message = error is ApiException
          ? error.message
          : 'Operation failed. Please try again.';
      emit(
        RoutinesLoaded(
          routines: _currentRoutines,
          actionError: message,
          actionErrorId: ++_errorId,
        ),
      );
    }
  }
}
