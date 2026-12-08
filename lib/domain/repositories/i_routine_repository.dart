import 'package:flutter_app/domain/models/routine.dart';

abstract class IRoutineRepository {
  Future<List<Routine>> getAllRoutines();
  Future<Routine> addRoutine(Routine routine);
  Future<Routine> updateRoutine(Routine routine);
  Future<void> deleteRoutine(String id);
  Future<void> clearCache();
}
