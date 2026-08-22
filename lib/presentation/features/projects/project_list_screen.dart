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
import '../../../domain/entities/org_role.dart';
import '../../../domain/entities/project.dart';
import '../../../domain/repositories/project_repository.dart';
import '../../../domain/usecases/delete_project_usecase.dart';
import '../auth/cubit/auth_session_cubit.dart';
import 'cubit/project_list_cubit.dart';
import 'widgets/create_edit_project_sheet.dart';

class ProjectListScreen extends StatelessWidget {
  const ProjectListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ProjectListCubit(
        sl<ProjectRepository>(),
        sl<AuthSessionCubit>(),
        sl<DeleteProjectUseCase>(),
      )..load(),
      child: const _ProjectListView(),
    );
  }
}

class _ProjectListView extends StatelessWidget {
  const _ProjectListView();

  @override
  Widget build(BuildContext context) {
    final role = switch (context.watch<AuthSessionCubit>().state) {
      AuthSessionAuthenticated(:final session) => session.role,
      _ => OrgRole.member,
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Projects')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showCreateEditProjectSheet(
          context,
          onSubmit: (name, description) =>
              context.read<ProjectListCubit>().createProject(name: name, description: description),
        ),
        icon: const Icon(Icons.add),
        label: const Text('New project'),
      ),
      body: BlocBuilder<ProjectListCubit, ProjectListState>(
        builder: (context, state) {
          return switch (state) {
            ProjectListInitial() || ProjectListLoading() => const LoadingView(message: 'Loading projects…'),
            ProjectListError(:final message) => ErrorView(
                message: message,
                onRetry: () => context.read<ProjectListCubit>().load(),
              ),
            ProjectListEmpty(:final isStale, :final cachedAt) => Column(
                children: [
                  if (isStale) StaleDataBanner(cachedAt: cachedAt),
                  Expanded(
                    child: EmptyView(
                      icon: Icons.folder_open_outlined,
                      message: 'No projects yet. Create your first project to get started.',
                      action: () => showCreateEditProjectSheet(
                        context,
                        onSubmit: (name, description) =>
                            context.read<ProjectListCubit>().createProject(name: name, description: description),
                      ),
                      actionLabel: 'New project',
                    ),
                  ),
                ],
              ),
            ProjectListSuccess(:final projects, :final isStale, :final cachedAt) => RefreshIndicator(
                onRefresh: () => context.read<ProjectListCubit>().refresh(),
                child: Column(
                  children: [
                    if (isStale) StaleDataBanner(cachedAt: cachedAt),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md, AppSpacing.md, AppSpacing.md, 96,
                        ),
                        itemCount: projects.length,
                        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) => _ProjectCard(
                          project: projects[index],
                          canDelete: role == OrgRole.orgAdmin,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          };
        },
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project, required this.canDelete});

  final Project project;
  final bool canDelete;

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete project?',
      message: 'This will permanently delete "${project.name}" and all of its tasks.',
    );
    if (!confirmed) return;
    if (!context.mounted) return;
    try {
      await context.read<ProjectListCubit>().deleteProject(project.id);
    } on AppException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push(AppRoutes.projectDetails(project.id)),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(project.name, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      project.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text('${project.taskCount} task${project.taskCount == 1 ? '' : 's'}'),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    showCreateEditProjectSheet(
                      context,
                      existing: project,
                      onSubmit: (name, description) => context.read<ProjectListCubit>().updateProject(
                            project.copyWith(name: name, description: description),
                          ),
                    );
                  } else if (value == 'delete') {
                    _delete(context);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                  if (canDelete) const PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
