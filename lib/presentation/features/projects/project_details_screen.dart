import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/injector.dart';
import '../../../core/errors/exceptions.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/stale_data_banner.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../domain/entities/app_user.dart';
import '../../../domain/entities/org_member_info.dart';
import '../../../domain/entities/org_role.dart';
import '../../../domain/entities/task_status.dart';
import '../../../domain/repositories/org_member_repository.dart';
import '../../../domain/repositories/project_repository.dart';
import '../../../domain/repositories/task_repository.dart';
import '../../../domain/usecases/assign_task_usecase.dart';
import '../../../domain/usecases/delete_project_usecase.dart';
import '../../../domain/usecases/task_filters.dart';
import '../../../domain/usecases/task_status_summary.dart';
import '../auth/cubit/auth_session_cubit.dart';
import '../tasks/cubit/org_members_cubit.dart';
import '../tasks/cubit/task_list_cubit.dart';
import '../tasks/widgets/task_filter_sheet.dart';
import '../tasks/widgets/task_list_tile.dart';
import 'cubit/project_details_cubit.dart';
import 'widgets/create_edit_project_sheet.dart';

AppUser? _findAssignee(List<OrgMemberInfo> members, String? assigneeId) {
  if (assigneeId == null) return null;
  for (final member in members) {
    if (member.user.id == assigneeId) return member.user;
  }
  return null;
}

class ProjectDetailsScreen extends StatelessWidget {
  const ProjectDetailsScreen({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => ProjectDetailsCubit(sl<ProjectRepository>(), sl<AuthSessionCubit>(), projectId)..load(),
        ),
        BlocProvider(
          create: (_) => TaskListCubit(
            sl<TaskRepository>(),
            sl<AssignTaskUseCase>(),
            sl<AuthSessionCubit>(),
            projectId,
          )..load(),
        ),
        BlocProvider(create: (_) => OrgMembersCubit(sl<OrgMemberRepository>(), sl<AuthSessionCubit>())),
      ],
      child: _ProjectDetailsView(projectId: projectId),
    );
  }
}

class _ProjectDetailsView extends StatelessWidget {
  const _ProjectDetailsView({required this.projectId});

  final String projectId;

  Future<void> _refreshAll(BuildContext context) => Future.wait([
        context.read<ProjectDetailsCubit>().load(),
        context.read<TaskListCubit>().refresh(),
      ]);

  Future<void> _deleteProject(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete project?',
      message: 'This will permanently delete this project and all of its tasks.',
    );
    if (!confirmed) return;
    if (!context.mounted) return;
    try {
      final authState = context.read<AuthSessionCubit>().state;
      final role = authState is AuthSessionAuthenticated ? authState.session.role : OrgRole.member;
      await sl<DeleteProjectUseCase>()(projectId: projectId, requesterRole: role);
      if (context.mounted) context.pop();
    } on AppException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = switch (context.watch<AuthSessionCubit>().state) {
      AuthSessionAuthenticated(:final session) => session.role,
      _ => OrgRole.member,
    };

    return Scaffold(
      appBar: AppBar(
        title: BlocBuilder<ProjectDetailsCubit, ProjectDetailsState>(
          builder: (context, state) => Text(state is ProjectDetailsSuccess ? state.project.name : 'Project'),
        ),
        actions: [
          BlocBuilder<ProjectDetailsCubit, ProjectDetailsState>(
            builder: (context, state) {
              if (state is! ProjectDetailsSuccess) return const SizedBox.shrink();
              final project = state.project;
              return PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    showCreateEditProjectSheet(
                      context,
                      existing: project,
                      onSubmit: (name, description) async {
                        await sl<ProjectRepository>().updateProject(
                          project.copyWith(name: name, description: description),
                        );
                        if (context.mounted) await context.read<ProjectDetailsCubit>().load();
                      },
                    );
                  } else if (value == 'delete') {
                    _deleteProject(context);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'edit', child: Text('Edit project')),
                  if (role == OrgRole.orgAdmin) const PopupMenuItem(value: 'delete', child: Text('Delete project')),
                ],
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await context.push<bool>(AppRoutes.createTask(projectId));
          if (context.mounted) await context.read<TaskListCubit>().refresh();
        },
        icon: const Icon(Icons.add_task),
        label: const Text('New task'),
      ),
      body: RefreshIndicator(
        onRefresh: () => _refreshAll(context),
        child: BlocBuilder<ProjectDetailsCubit, ProjectDetailsState>(
          builder: (context, projectState) {
            if (projectState is ProjectDetailsError) {
              return ErrorView(message: projectState.message, onRetry: () => context.read<ProjectDetailsCubit>().load());
            }
            return CustomScrollView(
              key: const Key('projectDetailsScrollView'),
              slivers: [
                if (projectState is ProjectDetailsSuccess)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Text(projectState.project.description),
                    ),
                  )
                else
                  const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(AppSpacing.md), child: LinearProgressIndicator())),
                SliverToBoxAdapter(
                  child: BlocBuilder<TaskListCubit, TaskListState>(
                    builder: (context, taskState) {
                      if (taskState is! TaskListSuccess) return const SizedBox.shrink();
                      final summary = summarizeTasksByStatus(taskState.allTasks);
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                        child: Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            for (final status in TaskStatus.values)
                              Chip(
                                avatar: StatusBadge(status: status),
                                label: Text('${summary[status]}'),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, 0),
                    child: Row(
                      children: [
                        Text('Tasks', style: Theme.of(context).textTheme.titleMedium),
                        const Spacer(),
                        BlocBuilder<TaskListCubit, TaskListState>(
                          builder: (context, taskState) {
                            final active = taskState is TaskListSuccess && !taskState.filters.isEmpty;
                            return TextButton.icon(
                              onPressed: () async {
                                final membersState = context.read<OrgMembersCubit>().state;
                                final members = membersState is OrgMembersSuccess ? membersState.members : const <OrgMemberInfo>[];
                                final cubit = context.read<TaskListCubit>();
                                final result = await showTaskFilterSheet(
                                  context,
                                  current: cubit.currentFilters,
                                  members: members,
                                );
                                if (result != null) cubit.applyFilters(result);
                              },
                              icon: Icon(active ? Icons.filter_alt : Icons.filter_alt_outlined),
                              label: Text(active ? 'Filters active' : 'Filter'),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                BlocBuilder<TaskListCubit, TaskListState>(
                  builder: (context, taskState) {
                    return switch (taskState) {
                      TaskListInitial() || TaskListLoading() =>
                        const SliverFillRemaining(hasScrollBody: false, child: LoadingView(message: 'Loading tasks…')),
                      TaskListError(:final message) => SliverFillRemaining(
                          hasScrollBody: false,
                          child: ErrorView(message: message, onRetry: () => context.read<TaskListCubit>().load()),
                        ),
                      TaskListEmpty(:final isStale, :final cachedAt) => SliverFillRemaining(
                          hasScrollBody: false,
                          child: Column(
                            children: [
                              if (isStale) StaleDataBanner(cachedAt: cachedAt),
                              const Expanded(
                                child: EmptyView(
                                  icon: Icons.task_alt,
                                  message: 'No tasks yet. Tap "New task" to add one.',
                                ),
                              ),
                            ],
                          ),
                        ),
                      TaskListSuccess(:final visibleTasks, :final isStale, :final cachedAt, :final filters) =>
                        SliverMainAxisGroup(
                          slivers: [
                            if (isStale)
                              SliverToBoxAdapter(
                                child: StaleDataBanner(cachedAt: cachedAt, pendingOpsCount: context.read<TaskListCubit>().pendingOpsCount),
                              ),
                            if (visibleTasks.isEmpty)
                              SliverToBoxAdapter(
                                child: EmptyView(
                                  icon: Icons.filter_alt_off_outlined,
                                  message: 'No tasks match the current filters.',
                                  action: !filters.isEmpty ? () => context.read<TaskListCubit>().applyFilters(const TaskFilters()) : null,
                                  actionLabel: 'Clear filters',
                                ),
                              )
                            else
                              SliverPadding(
                                padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, 96),
                                sliver: SliverList.separated(
                                  itemCount: visibleTasks.length,
                                  separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
                                  itemBuilder: (context, index) {
                                    final task = visibleTasks[index];
                                    final membersState = context.watch<OrgMembersCubit>().state;
                                    final members = membersState is OrgMembersSuccess ? membersState.members : const <OrgMemberInfo>[];
                                    final assignee = _findAssignee(members, task.assigneeId);
                                    return TaskListTile(
                                      task: task,
                                      assignee: assignee,
                                      onTap: () async {
                                        await context.push<bool>(AppRoutes.taskDetails(projectId, task.id));
                                        if (context.mounted) await context.read<TaskListCubit>().refresh();
                                      },
                                    );
                                  },
                                ),
                              ),
                          ],
                        ),
                    };
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
