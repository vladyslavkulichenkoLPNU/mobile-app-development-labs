import 'package:equatable/equatable.dart';
import 'package:flutter_app/domain/models/user.dart';

sealed class ProfileState extends Equatable {
  const ProfileState();

  @override
  List<Object?> get props => const [];
}

final class ProfileInitial extends ProfileState {
  const ProfileInitial();
}

final class ProfileLoading extends ProfileState {
  const ProfileLoading();
}

final class ProfileLoaded extends ProfileState {
  final User user;
  final bool isLoggingOut;
  final String? actionError;
  final int actionErrorId;

  const ProfileLoaded({
    required this.user,
    this.isLoggingOut = false,
    this.actionError,
    this.actionErrorId = 0,
  });

  @override
  List<Object?> get props => [user, isLoggingOut, actionError, actionErrorId];
}

final class ProfileEmpty extends ProfileState {
  const ProfileEmpty();
}

final class ProfileError extends ProfileState {
  final String message;

  const ProfileError(this.message);

  @override
  List<Object?> get props => [message];
}

final class ProfileLoggedOut extends ProfileState {
  const ProfileLoggedOut();
}
