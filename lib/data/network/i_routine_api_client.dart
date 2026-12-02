import 'package:flutter_app/data/models/routine_dto.dart';

abstract class IRoutineApiClient {
  Future<List<RoutineDto>> fetchRoutines();
  Future<RoutineDto> createRoutine(RoutineDto routine);
  Future<RoutineDto> updateRoutine(RoutineDto routine);
  Future<void> deleteRoutine(String id);
}
