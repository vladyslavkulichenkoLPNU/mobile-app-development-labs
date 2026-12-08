import 'package:flutter_app/domain/exceptions/api_exception.dart';
import 'package:flutter_app/domain/models/routine.dart';
import 'package:flutter_app/domain/repositories/i_routine_repository.dart';
import 'package:flutter_app/logic/routines/routines_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RoutinesCubit extends Cubit<RoutinesState> {
  final IRoutineRepository _routineRepository;

  List<Routine> _routines = const <Routine>[];
  int _stateVersion = 0;
  int _errorId = 0;
  bool _isMutating = false;

  RoutinesCubit({required this._routineRepository})
    : super(const RoutinesInitial());

  Future<void> loadRoutines({bool showLoading = true}) async {
    if (isClosed) return;

    final requestVersion = ++_stateVersion;
    if (showLoading || state is! RoutinesLoaded) {
      emit(const RoutinesLoading());
    }

    try {
      final fetched = await _routineRepository.getAllRoutines();
      if (isClosed || requestVersion != _stateVersion) return;

      _routines = List<Routine>.unmodifiable(fetched);
      emit(RoutinesLoaded(routines: _routines, isMutating: _isMutating));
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
      return [..._routines, created];
    });
  }

  Future<void> updateRoutine(Routine updated) {
    return _runMutation(() async {
      final saved = await _routineRepository.updateRoutine(updated);
      final next = List<Routine>.of(_routines);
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
      return _routines.where((item) => item.id != id).toList();
    });
  }

  Future<void> _runMutation(Future<List<Routine>> Function() action) async {
    if (_isMutating || isClosed) return;

    _isMutating = true;
    if (state is RoutinesLoaded) {
      emit(RoutinesLoaded(routines: _routines, isMutating: true));
    }

    try {
      final next = await action();
      if (isClosed) return;

      _stateVersion++;
      _isMutating = false;
      _routines = List<Routine>.unmodifiable(next);
      emit(RoutinesLoaded(routines: _routines));
    } catch (error) {
      if (isClosed) return;

      _isMutating = false;
      final message = error is ApiException
          ? error.message
          : 'Operation failed. Please try again.';
      emit(
        RoutinesLoaded(
          routines: _routines,
          actionError: message,
          actionErrorId: ++_errorId,
        ),
      );
    }
  }
}
