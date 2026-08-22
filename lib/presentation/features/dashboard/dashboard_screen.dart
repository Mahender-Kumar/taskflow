import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/injector.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../domain/repositories/project_repository.dart';
import '../../../domain/repositories/task_repository.dart';
import '../auth/cubit/auth_session_cubit.dart';
import 'cubit/dashboard_cubit.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DashboardCubit(sl<ProjectRepository>(), sl<TaskRepository>(), sl<AuthSessionCubit>()),
      child: const _DashboardView(),
    );
  }
}

class _DashboardView extends StatelessWidget {
  const _DashboardView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: BlocBuilder<DashboardCubit, DashboardState>(
        builder: (context, state) {
          return switch (state) {
            DashboardLoading() => const LoadingView(),
            DashboardError(:final message) => ErrorView(message: message, onRetry: () => context.read<DashboardCubit>().load()),
            DashboardSuccess() => RefreshIndicator(
                onRefresh: () => context.read<DashboardCubit>().load(),
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  children: [
                    Text('Welcome back, ${state.userName.split(' ').first}', style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Expanded(child: _StatCard(label: 'Projects', value: '${state.projectCount}', icon: Icons.folder_outlined)),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: _StatCard(label: 'Total tasks', value: '${state.totalTaskCount}', icon: Icons.checklist_outlined)),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _StatCard(
                      label: 'Your open tasks',
                      value: '${state.myOpenTaskCount}',
                      icon: Icons.person_outline,
                      wide: true,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton.tonalIcon(
                      onPressed: () => context.go(AppRoutes.projects),
                      icon: const Icon(Icons.arrow_forward),
                      label: const Text('View projects'),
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

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.icon, this.wide = false});

  final String label;
  final String value;
  final IconData icon;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min,
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: AppSpacing.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: Theme.of(context).textTheme.headlineSmall),
                Text(label, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
