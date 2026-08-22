import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/di/injector.dart';
import '../../../core/errors/exceptions.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/priority_badge.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../domain/entities/org_member_info.dart';
import '../../../domain/entities/task_priority.dart';
import '../../../domain/entities/task_status.dart';
import '../../../domain/repositories/org_member_repository.dart';
import '../../../domain/repositories/task_repository.dart';
import '../../../domain/usecases/assign_task_usecase.dart';
import '../auth/cubit/auth_session_cubit.dart';
import 'cubit/org_members_cubit.dart';
import 'cubit/task_details_cubit.dart';
import 'widgets/assignee_picker.dart';

String _assigneeName(List<OrgMemberInfo> members, String? assigneeId) {
  if (assigneeId == null) return 'Unassigned';
  for (final member in members) {
    if (member.user.id == assigneeId) return member.user.name;
  }
  return 'Unknown user';
}

class TaskDetailsScreen extends StatelessWidget {
  const TaskDetailsScreen({super.key, required this.projectId, required this.taskId});

  final String projectId;
  final String taskId;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => TaskDetailsCubit(
            sl<TaskRepository>(),
            sl<AssignTaskUseCase>(),
            sl<AuthSessionCubit>(),
            taskId,
          )..load(),
        ),
        BlocProvider(create: (_) => OrgMembersCubit(sl<OrgMemberRepository>(), sl<AuthSessionCubit>())),
      ],
      child: _TaskDetailsView(projectId: projectId),
    );
  }
}

class _TaskDetailsView extends StatelessWidget {
  const _TaskDetailsView({required this.projectId});

  final String projectId;

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete task?',
      message: 'This will permanently delete this task.',
    );
    if (!confirmed) return;
    if (!context.mounted) return;
    try {
      await context.read<TaskDetailsCubit>().delete();
      if (context.mounted) context.pop(true);
    } on AppException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _runMutation(BuildContext context, Future<void> Function() action) async {
    try {
      await action();
    } on AppException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _assign(BuildContext context, String? currentAssigneeId) async {
    final membersState = context.read<OrgMembersCubit>().state;
    final members = membersState is OrgMembersSuccess ? membersState.members : const <OrgMemberInfo>[];
    final result = await showAssigneePicker(context, members: members, currentAssigneeId: currentAssigneeId);
    if (result == null || !context.mounted) return;
    try {
      await context.read<TaskDetailsCubit>().assignUser(result.userId);
    } on AppException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Task details'),
        actions: [
          BlocBuilder<TaskDetailsCubit, TaskDetailsState>(
            builder: (context, state) {
              if (state is! TaskDetailsSuccess) return const SizedBox.shrink();
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () async {
                      await context.push<bool>(AppRoutes.editTask(projectId, state.task.id), extra: state.task);
                      if (context.mounted) await context.read<TaskDetailsCubit>().load();
                    },
                  ),
                  IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _delete(context)),
                ],
              );
            },
          ),
        ],
      ),
      body: BlocConsumer<TaskDetailsCubit, TaskDetailsState>(
        listener: (context, state) {},
        builder: (context, state) {
          return switch (state) {
            TaskDetailsLoading() => const LoadingView(),
            TaskDetailsError(:final message) => ErrorView(
                message: message,
                onRetry: () => context.read<TaskDetailsCubit>().load(),
              ),
            TaskDetailsSuccess(:final task) => ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  Text(task.title, style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(spacing: AppSpacing.sm, children: [StatusBadge(status: task.status), PriorityBadge(priority: task.priority)]),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Description', style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 4),
                  Text(task.description.isEmpty ? 'No description.' : task.description),
                  const SizedBox(height: AppSpacing.lg),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.event_outlined),
                    title: const Text('Due date'),
                    subtitle: Text(task.dueDate != null ? DateFormat.yMMMd().format(task.dueDate!) : 'No due date'),
                  ),
                  BlocBuilder<OrgMembersCubit, OrgMembersState>(
                    builder: (context, membersState) {
                      final members = membersState is OrgMembersSuccess ? membersState.members : const <OrgMemberInfo>[];
                      final assigneeName = _assigneeName(members, task.assigneeId);
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.person_outline),
                        title: const Text('Assignee'),
                        subtitle: Text(assigneeName),
                        trailing: TextButton(
                          onPressed: () => _assign(context, task.assigneeId),
                          child: const Text('Change'),
                        ),
                      );
                    },
                  ),
                  const Divider(height: AppSpacing.xl),
                  Text('Status', style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: AppSpacing.sm,
                    children: [
                      for (final status in TaskStatus.values)
                        ChoiceChip(
                          label: Text(status.label),
                          selected: task.status == status,
                          onSelected: (_) => _runMutation(context, () => context.read<TaskDetailsCubit>().updateStatus(status)),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Priority', style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: AppSpacing.sm,
                    children: [
                      for (final priority in TaskPriority.values)
                        ChoiceChip(
                          label: Text(priority.label),
                          selected: task.priority == priority,
                          onSelected: (_) => _runMutation(context, () => context.read<TaskDetailsCubit>().updatePriority(priority)),
                        ),
                    ],
                  ),
                ],
              ),
          };
        },
      ),
    );
  }
}
