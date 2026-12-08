import 'package:flutter_app/domain/exceptions/api_exception.dart';
import 'package:flutter_app/domain/repositories/i_user_repository.dart';
import 'package:flutter_app/domain/services/i_connectivity_service.dart';
import 'package:flutter_app/logic/auth/auth_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AuthCubit extends Cubit<AuthState> {
  final IUserRepository _userRepository;
  final IConnectivityService _connectivityService;

  AuthCubit({required this._userRepository, required this._connectivityService})
    : super(const AuthInitial());

  Future<void> login({required String email, required String password}) async {
    if (state is AuthLoading || isClosed) return;

    emit(const AuthLoading());

    try {
      final isConnected = await _connectivityService.hasConnection();
      if (isClosed) return;

      if (!isConnected) {
        emit(
          const AuthOffline(
            'No internet connection. Please connect to log in.',
          ),
        );
        return;
      }

      final success = await _userRepository.login(email.trim(), password);
      if (isClosed) return;

      if (success) {
        emit(const AuthSuccess());
      } else {
        emit(const AuthFailure('Invalid email or password.'));
      }
    } catch (error) {
      if (isClosed) return;
      final message = error is ApiException
          ? error.message
          : 'Login failed. Please try again.';
      emit(AuthFailure(message));
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (state is AuthLoading || isClosed) return;

    emit(const AuthLoading());

    try {
      final success = await _userRepository.register(
        name.trim(),
        email.trim(),
        password,
      );
      if (isClosed) return;

      if (success) {
        emit(const AuthSuccess());
      } else {
        emit(const AuthFailure('User with this email already exists.'));
      }
    } catch (error) {
      if (isClosed) return;
      final message = error is ApiException
          ? error.message
          : 'Registration failed. Please try again.';
      emit(AuthFailure(message));
    }
  }
}
