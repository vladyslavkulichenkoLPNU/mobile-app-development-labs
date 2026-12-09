import 'package:flutter_app/domain/models/routine.dart';
import 'package:flutter_app/logic/home_tab/home_tab.dart';
import 'package:flutter_app/logic/home_tab/home_tab_cubit.dart';
import 'package:flutter_app/logic/monitoring/monitoring_cubit.dart';
import 'package:flutter_app/logic/monitoring/monitoring_state.dart';
import 'package:flutter_app/logic/routines/routines_cubit.dart';
import 'package:flutter_app/logic/routines/routines_state.dart';
import 'package:flutter_app/ui/screens/tabs/monitoring_tab.dart';
import 'package:flutter_app/ui/screens/tabs/routines_tab.dart';
import 'package:flutter_app/ui/widgets/confirm_dialog.dart';
import 'package:flutter_app/ui/widgets/home_scaffold.dart';
import 'package:flutter_app/ui/widgets/routine_form_dialog.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  bool _isMutating(RoutinesState state) {
    return state is RoutinesLoaded && state.isMutating;
  }

  Future<void> _saveRoutine(BuildContext context, [Routine? existing]) async {
    final routinesCubit = context.read<RoutinesCubit>();
    if (_isMutating(routinesCubit.state)) return;

    final result = await showRoutineFormDialog(
      context: context,
      initialRoutine: existing,
    );
    if (result == null || !context.mounted) return;

    await (existing == null
        ? routinesCubit.addRoutine(result)
        : routinesCubit.updateRoutine(result));
  }

  Future<void> _deleteRoutine(BuildContext context, Routine routine) async {
    final routinesCubit = context.read<RoutinesCubit>();
    if (_isMutating(routinesCubit.state)) return;

    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Delete Routine',
      content: 'Are you sure you want to delete "${routine.title}"?',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !context.mounted) return;

    await routinesCubit.deleteRoutine(routine.id);
  }

  Widget _buildTabBody(
    BuildContext context,
    HomeTab selectedTab,
    MonitoringState monitoringState,
    RoutinesState routinesState,
  ) {
    final routinesCubit = context.read<RoutinesCubit>();
    if (selectedTab == HomeTab.routines) {
      return RoutinesTab(
        state: routinesState,
        onRefresh: routinesCubit.refresh,
        onRetry: routinesCubit.loadRoutines,
        onToggle: routinesCubit.toggleRoutine,
        onEdit: (routine) => _saveRoutine(context, routine),
        onDelete: (routine) => _deleteRoutine(context, routine),
      );
    }
    return MonitoringTab(
      status: monitoringState.mqttStatus,
      latestReading: monitoringState.latestReading,
      isOffline: monitoringState.isOffline,
      onReconnect: context.read<MonitoringCubit>().reconnect,
    );
  }

  void _showActionErrorSnackBar(BuildContext context, String message) {
    final colorScheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, style: TextStyle(color: colorScheme.onError)),
          backgroundColor: colorScheme.error,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<MonitoringCubit, MonitoringState>(
          listenWhen: (previous, current) =>
              previous.reconnectSignal != current.reconnectSignal,
          listener: (context, _) => context.read<RoutinesCubit>().refresh(),
        ),
        BlocListener<RoutinesCubit, RoutinesState>(
          listenWhen: (previous, current) {
            if (current is! RoutinesLoaded || current.actionError == null) {
              return false;
            }
            if (previous is RoutinesLoaded) {
              return previous.actionErrorId != current.actionErrorId;
            }
            return true;
          },
          listener: (context, state) {
            if (state is RoutinesLoaded && state.actionError != null) {
              _showActionErrorSnackBar(context, state.actionError!);
            }
          },
        ),
      ],
      child: BlocBuilder<HomeTabCubit, HomeTab>(
        builder: (context, selectedTab) =>
            BlocBuilder<MonitoringCubit, MonitoringState>(
              builder: (context, monitoringState) =>
                  BlocBuilder<RoutinesCubit, RoutinesState>(
                    builder: (context, routinesState) => HomeScaffold(
                      selectedTab: selectedTab,
                      isOffline: monitoringState.isOffline,
                      isMutating: _isMutating(routinesState),
                      onTabSelected: context.read<HomeTabCubit>().selectTab,
                      onAddRoutine: () => _saveRoutine(context),
                      body: _buildTabBody(
                        context,
                        selectedTab,
                        monitoringState,
                        routinesState,
                      ),
                    ),
                  ),
            ),
      ),
    );
  }
}
