import 'package:flutter_app/domain/models/routine.dart';
import 'package:flutter_app/ui/utils/routine_icons.dart';
import 'package:flutter_app/ui/utils/time_parser.dart';
import 'package:flutter_app/ui/widgets/routine_form_fields.dart';
import 'package:material_ui/material_ui.dart';

Future<Routine?> showRoutineFormDialog({
  required BuildContext context,
  Routine? initialRoutine,
}) {
  return showDialog<Routine>(
    context: context,
    builder: (context) => _RoutineFormDialog(initialRoutine: initialRoutine),
  );
}

class _RoutineFormDialog extends StatefulWidget {
  final Routine? initialRoutine;

  const _RoutineFormDialog({this.initialRoutine});

  @override
  State<_RoutineFormDialog> createState() => _RoutineFormDialogState();
}

class _RoutineFormDialogState extends State<_RoutineFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _timeController;
  late final TextEditingController _subtitleController;
  late final ValueNotifier<String> _selectedIconNotifier;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialRoutine;
    _titleController = TextEditingController(text: initial?.title ?? '');
    _timeController = TextEditingController(text: initial?.time ?? '');
    _subtitleController = TextEditingController(text: initial?.subtitle ?? '');
    final initialIcon = initial?.icon;
    _selectedIconNotifier = ValueNotifier<String>(
      initialIcon != null && RoutineIcons.icons.containsKey(initialIcon)
          ? initialIcon
          : RoutineIcons.icons.keys.first,
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _timeController.dispose();
    _subtitleController.dispose();
    _selectedIconNotifier.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeParser.parseOrNow(_timeController.text),
    );
    if (picked == null || !mounted) return;
    _timeController.text = picked.format(context).replaceAll('\u202F', ' ');
  }

  void _handleSave() {
    if (!_formKey.currentState!.validate()) return;

    final title = _titleController.text.trim();
    final time = _timeController.text.trim();
    final subtitle = _subtitleController.text.trim();
    final existing = widget.initialRoutine;

    final routine = existing != null
        ? existing.copyWith(
            title: title,
            time: time,
            subtitle: subtitle,
            icon: _selectedIconNotifier.value,
          )
        : Routine(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            time: time,
            title: title,
            subtitle: subtitle,
            icon: _selectedIconNotifier.value,
          );

    Navigator.pop(context, routine);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialRoutine != null;

    return AlertDialog(
      title: Text(isEditing ? 'Edit Routine' : 'New Routine'),
      content: ValueListenableBuilder<String>(
        valueListenable: _selectedIconNotifier,
        builder: (context, selectedIcon, _) => RoutineFormFields(
          formKey: _formKey,
          titleController: _titleController,
          timeController: _timeController,
          subtitleController: _subtitleController,
          selectedIcon: selectedIcon,
          onPickTime: _pickTime,
          onIconSelected: (icon) => _selectedIconNotifier.value = icon,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _handleSave,
          child: Text(isEditing ? 'Save' : 'Add'),
        ),
      ],
    );
  }
}
