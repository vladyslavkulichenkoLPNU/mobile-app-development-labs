import 'package:flutter_app/domain/models/routine.dart';
import 'package:flutter_app/domain/repositories/i_routine_repository.dart';

abstract class IRoutineCache implements IRoutineRepository {
  Future<void> replaceAll(List<Routine> routines);
}
