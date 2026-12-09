import 'package:equatable/equatable.dart';
import 'package:flutter_app/domain/models/routine.dart';

sealed class RoutinesState extends Equatable {
  const RoutinesState();

  @override
  List<Object?> get props => const [];
}

final class RoutinesInitial extends RoutinesState {
  const RoutinesInitial();
}

final class RoutinesLoading extends RoutinesState {
  const RoutinesLoading();
}

final class RoutinesLoaded extends RoutinesState {
  final List<Routine> routines;
  final bool isMutating;
  final String? actionError;
  final int actionErrorId;

  const RoutinesLoaded({
    required this.routines,
    this.isMutating = false,
    this.actionError,
    this.actionErrorId = 0,
  });

  @override
  List<Object?> get props => [routines, isMutating, actionError, actionErrorId];
}

final class RoutinesError extends RoutinesState {
  final String message;

  const RoutinesError(this.message);

  @override
  List<Object?> get props => [message];
}
