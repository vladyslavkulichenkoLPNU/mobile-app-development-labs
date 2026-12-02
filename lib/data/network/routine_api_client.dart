import 'package:dio/dio.dart';
import 'package:flutter_app/data/models/routine_dto.dart';
import 'package:flutter_app/data/network/api_error_mapper.dart';
import 'package:flutter_app/data/network/i_routine_api_client.dart';
import 'package:flutter_app/domain/exceptions/api_exception.dart';

class RoutineApiClient implements IRoutineApiClient {
  static const String routinesPath = '/routines';

  final Dio _dio;

  const RoutineApiClient(this._dio);

  void _ensureSuccessStatus(Response<dynamic> response) {
    final status = response.statusCode;
    if (status == null || status < 200 || status >= 300) {
      throw ApiErrorMapper.fromStatusCode(status);
    }
  }

  RoutineDto _parseSingleRoutine(Object? data) {
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Expected routine JSON object.');
    }
    return RoutineDto.fromJson(data);
  }

  String _routinePathById(String id) {
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) {
      throw const ApiException('Routine id must not be empty.');
    }
    return '$routinesPath/${Uri.encodeComponent(trimmedId)}';
  }

  @override
  Future<List<RoutineDto>> fetchRoutines() async {
    try {
      final response = await _dio.get<dynamic>(routinesPath);
      _ensureSuccessStatus(response);

      final data = response.data;
      if (data is! List<dynamic>) {
        throw const FormatException('Expected list of routines.');
      }

      return data.map<RoutineDto>(_parseSingleRoutine).toList();
    } catch (error) {
      throw ApiErrorMapper.fromError(error);
    }
  }

  @override
  Future<RoutineDto> createRoutine(RoutineDto routine) async {
    try {
      final response = await _dio.post<dynamic>(
        routinesPath,
        data: routine.toJson(),
      );
      _ensureSuccessStatus(response);
      return _parseSingleRoutine(response.data);
    } catch (error) {
      throw ApiErrorMapper.fromError(error);
    }
  }

  @override
  Future<RoutineDto> updateRoutine(RoutineDto routine) async {
    try {
      final response = await _dio.put<dynamic>(
        _routinePathById(routine.id),
        data: routine.toJson(),
      );
      _ensureSuccessStatus(response);
      return _parseSingleRoutine(response.data);
    } catch (error) {
      throw ApiErrorMapper.fromError(error);
    }
  }

  @override
  Future<void> deleteRoutine(String id) async {
    try {
      final response = await _dio.delete<dynamic>(_routinePathById(id));
      _ensureSuccessStatus(response);
    } catch (error) {
      throw ApiErrorMapper.fromError(error);
    }
  }
}
