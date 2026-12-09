import 'package:flutter_app/domain/exceptions/api_exception.dart';
import 'package:flutter_app/domain/repositories/i_routine_repository.dart';
import 'package:flutter_app/domain/repositories/i_user_repository.dart';
import 'package:flutter_app/domain/services/i_mqtt_service.dart';
import 'package:flutter_app/logic/profile/profile_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ProfileCubit extends Cubit<ProfileState> {
  final IUserRepository _userRepository;
  final IRoutineRepository _routineRepository;
  final IMqttService _mqttService;
  int _errorId = 0;

  ProfileCubit({
    required this._userRepository,
    required this._routineRepository,
    required this._mqttService,
  }) : super(const ProfileInitial());

  Future<void> loadProfile() async {
    if (state is ProfileLoading || isClosed) return;

    emit(const ProfileLoading());

    try {
      final user = await _userRepository.getCurrentUser();
      if (isClosed) return;

      if (user == null) {
        emit(const ProfileEmpty());
      } else {
        emit(ProfileLoaded(user: user));
      }
    } catch (error) {
      if (isClosed) return;
      final message = error is ApiException
          ? error.message
          : 'Failed to load profile. Please try again.';
      emit(ProfileError(message));
    }
  }

  Future<void> logout() async {
    final currentState = state;
    if (currentState is! ProfileLoaded ||
        currentState.isLoggingOut ||
        isClosed) {
      return;
    }

    emit(ProfileLoaded(user: currentState.user, isLoggingOut: true));

    try {
      await _userRepository.logout();
      _mqttService.disconnect(clearReading: true);
      try {
        await _routineRepository.clearCache();
      } catch (_) {
        // Session is already cleared; ignore cache cleanup errors.
      }
      if (isClosed) return;

      emit(const ProfileLoggedOut());
    } catch (error) {
      if (isClosed) return;
      final message = error is ApiException
          ? error.message
          : 'Failed to log out. Please try again.';
      emit(
        ProfileLoaded(
          user: currentState.user,
          actionError: message,
          actionErrorId: ++_errorId,
        ),
      );
    }
  }
}
