import 'package:flutter_app/domain/models/routine.dart';
import 'package:flutter_app/logic/routines/routines_state.dart';
import 'package:flutter_app/ui/utils/routine_icons.dart';
import 'package:flutter_app/ui/widgets/async_error_view.dart';
import 'package:flutter_app/ui/widgets/centered_content.dart';
import 'package:flutter_app/ui/widgets/routine_card.dart';
import 'package:material_ui/material_ui.dart';

class RoutinesTab extends StatelessWidget {
  final RoutinesState state;
  final Future<void> Function() onRefresh;
  final VoidCallback onRetry;
  final void Function(Routine routine, bool value) onToggle;
  final ValueChanged<Routine> onEdit;
  final ValueChanged<Routine> onDelete;

  const RoutinesTab({
    required this.state,
    required this.onRefresh,
    required this.onRetry,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  Widget _buildEmptyState() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No routines yet. Tap + to add one.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildList(List<Routine> routines) {
    return CenteredContent(
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: routines.length,
        itemBuilder: (context, index) {
          final routine = routines[index];
          return RoutineCard(
            time: routine.time,
            title: routine.title,
            subtitle: routine.subtitle,
            icon: RoutineIcons.fromName(routine.icon),
            isActive: routine.isActive,
            onChanged: (bool value) => onToggle(routine, value),
            onEdit: () => onEdit(routine),
            onDelete: () => onDelete(routine),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return switch (state) {
      RoutinesInitial() ||
      RoutinesLoading() => const Center(child: CircularProgressIndicator()),
      RoutinesError(:final message) => AsyncErrorView(
        message: message,
        onRetry: onRetry,
      ),
      RoutinesLoaded(:final routines) => RefreshIndicator(
        onRefresh: onRefresh,
        child: routines.isEmpty ? _buildEmptyState() : _buildList(routines),
      ),
    };
  }
}
