import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/di/injector.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/validators.dart';
import '../../../domain/entities/task_item.dart';
import '../../../domain/entities/task_priority.dart';
import '../../../domain/repositories/task_repository.dart';
import '../auth/cubit/auth_session_cubit.dart';
import 'cubit/create_edit_task_cubit.dart';

class CreateEditTaskScreen extends StatelessWidget {
  const CreateEditTaskScreen({super.key, required this.projectId, this.existing});

  final String projectId;
  final TaskItem? existing;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => CreateEditTaskCubit(sl<TaskRepository>(), sl<AuthSessionCubit>(), projectId, existing: existing),
      child: _CreateEditTaskView(existing: existing),
    );
  }
}

class _CreateEditTaskView extends StatefulWidget {
  const _CreateEditTaskView({this.existing});

  final TaskItem? existing;

  @override
  State<_CreateEditTaskView> createState() => _CreateEditTaskViewState();
}

class _CreateEditTaskViewState extends State<_CreateEditTaskView> {
  final _formKey = GlobalKey<FormState>();
  late final _titleController = TextEditingController(text: widget.existing?.title);
  late final _descriptionController = TextEditingController(text: widget.existing?.description);
  late TaskPriority _priority = widget.existing?.priority ?? TaskPriority.medium;
  late DateTime? _dueDate = widget.existing?.dueDate;

  bool get _isEdit => widget.existing != null;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<CreateEditTaskCubit>().submit(
          title: _titleController.text,
          description: _descriptionController.text,
          priority: _priority,
          dueDate: _dueDate,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit task' : 'New task')),
      body: BlocListener<CreateEditTaskCubit, CreateEditTaskState>(
        listener: (context, state) {
          if (state is CreateEditTaskFailure) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(state.message)));
          } else if (state is CreateEditTaskSuccess) {
            context.pop(true);
          }
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(labelText: 'Title'),
                  validator: (v) => Validators.requiredText(v, field: 'Title'),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(labelText: 'Description'),
                  minLines: 3,
                  maxLines: 6,
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<TaskPriority>(
                  initialValue: _priority,
                  decoration: const InputDecoration(labelText: 'Priority'),
                  items: [for (final p in TaskPriority.values) DropdownMenuItem(value: p, child: Text(p.label))],
                  onChanged: (value) => setState(() => _priority = value ?? _priority),
                ),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  onPressed: _pickDueDate,
                  icon: const Icon(Icons.event_outlined),
                  label: Text(_dueDate == null ? 'Set due date' : DateFormat.yMMMd().format(_dueDate!)),
                ),
                if (_dueDate != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(onPressed: () => setState(() => _dueDate = null), child: const Text('Clear due date')),
                  ),
                const SizedBox(height: AppSpacing.lg),
                BlocBuilder<CreateEditTaskCubit, CreateEditTaskState>(
                  builder: (context, state) {
                    final loading = state is CreateEditTaskSubmitting;
                    return FilledButton(
                      onPressed: loading ? null : _submit,
                      child: loading
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Text(_isEdit ? 'Save changes' : 'Create task'),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
